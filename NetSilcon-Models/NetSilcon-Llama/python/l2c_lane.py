"""
NetSilcon-Llama, attention on the lanes: the bit-exact reference for firmware v3 (llama.c, kind 4).

Everything is as in l2c_int8.Int8Model except attention, which now uses the 96 lanes for both
of its multiply-adds and leaves only table look-ups and adds to the RISC-V core:

  scores (lanes)   s8[p] = clamp8(round(q_h . k_p / 2^SS))       positions on the lanes, 8 inputs
                   one s8 unit = U nats (U = 2^SS / (2^(2 E_qkv) sqrt(head_size)))
  softmax (CPU)    diff = max(s8) - s8                            0..255
                   tot  = sum EXP16[diff]                         EXP16[d] = round(32767 exp(-d U))
                   off  = OFF[log index of tot]                   ~ round(SUB ln(tot / 32767) / U)
                   p16  = PQ[min(SUB diff + off, last)]             PQ[j] = round(16383 exp(-j U / SUB))
                   p16 = normalised probability, 14 bits, split hi = p16 >> 7, lo = p16 & 127
  values (lanes)   o = clamp8(round(sum hi v / 2^SV) + round(sum lo v / 2^(SV + 7)))
                   two tiles, same weights (the V cache, positions = inputs), SV = 7 - (E_att - E_qkv)

No multiply and no divide on the CPU for attention. The log index of tot: b = highest set bit
(14..22), m = the next 7 bits, index (b - 14) * 128 + m.
"""
import numpy as np
import l2c_int8 as Q

SQ = 16383                     # PQ[0]: p16 <= 127 * 128 + 127, hi and lo both fit int8
LOG_M = 7                      # mantissa bits of the log index
SUB = 16                       # PQ steps per score unit (the offset's resolution)


def tables(U):
    exp16 = np.array([int(round(32767 * np.exp(-d * U))) for d in range(256)], dtype=np.int64)
    n_off = (22 - 14 + 1) << LOG_M
    off = np.zeros(n_off, dtype=np.int64)
    for i in range(n_off):
        b, mm = 14 + (i >> LOG_M), i & ((1 << LOG_M) - 1)
        mid = (1 + (mm + 0.5) / (1 << LOG_M)) * 2.0 ** b       # middle of the bin
        off[i] = max(0, int(round(SUB * np.log(mid / 32767) / U)))
    n_pq = SUB * 255 + int(off.max()) + 1
    pq = np.array([int(round(SQ * np.exp(-j * U / SUB))) for j in range(n_pq)], dtype=np.int64)
    pq = pq[:int(np.argmax(pq == 0)) + 1] if (pq == 0).any() else np.append(pq, 0)   # ends at its first 0
    return exp16, off, pq


def log_index(tot):
    b = int(tot).bit_length() - 1
    assert 14 <= b <= 22, tot
    return ((b - 14) << LOG_M) | ((int(tot) >> (b - LOG_M)) & ((1 << LOG_M) - 1))


class LaneModel(Q.Int8Model):
    def __init__(self, c, W, E, seq_len=256, SS=None):
        super().__init__(c, W, E, seq_len)
        e = self.E["qkv"]
        self.SS = 6 if SS is None else SS
        self.U = 2.0 ** self.SS / (2 ** (2 * e) * np.sqrt(c.head_size))
        self.SV = 7 - (self.E["att"] - e)
        assert 0 <= self.SV <= 16
        self.exp16, self.off, self.pq = tables(self.U)

    def attention(self, l, q, pos):
        c, hs = self.c, self.c.head_size
        out = np.zeros(c.dim, dtype=np.int64)
        for h in range(c.n_heads):
            kh = h // c.kv_mul
            K = self.kc[l, :pos + 1, kh * hs:(kh + 1) * hs]; V = self.vc[l, :pos + 1, kh * hs:(kh + 1) * hs]
            acc = K @ q[h * hs:(h + 1) * hs]
            assert np.abs(acc).max() < Q.ACC_LIMIT
            s8 = np.clip(Q.rshift_round(acc, self.SS), -128, 127)
            diff = s8.max() - s8
            tot = int(self.exp16[diff].sum())
            off = int(self.off[log_index(tot)])
            p16 = self.pq[np.minimum(SUB * diff + off, len(self.pq) - 1)]
            hi, lo = p16 >> 7, p16 & 127
            a_hi, a_lo = hi @ V, lo @ V
            assert np.abs(a_lo).max() < Q.ACC_LIMIT
            o_hi = np.clip(Q.rshift_round(a_hi, self.SV), -128, 127)
            o_lo = np.clip(Q.rshift_round(a_lo, self.SV + 7), -128, 127)
            out[h * hs:(h + 1) * hs] = np.clip(o_hi + o_lo, -128, 127)
        return out


class LaneRopeModel(LaneModel):
    """RoPE on the lanes too: per position one tile, cos / sin as int8 c7 = round(c14 * 127 / 2^14),
    out = clamp8(round((a c7 - b s7) / 2^7))"""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.cos7 = (self.cos * 127 + 8192) >> 14
        self.sin7 = (self.sin * 127 + 8192) >> 14

    def rope(self, v, pos):
        hs = self.c.head_size
        a, b = v[0::2], v[1::2]
        j = (np.arange(0, len(v), 2) % hs) // 2
        c, s = self.cos7[pos, j], self.sin7[pos, j]
        out = np.empty_like(v)
        out[0::2] = np.clip(Q.rshift_round(a * c - b * s, 7), -128, 127)
        out[1::2] = np.clip(Q.rshift_round(a * s + b * c, 7), -128, 127)
        return out
