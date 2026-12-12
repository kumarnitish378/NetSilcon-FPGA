"""
NetSilcon-Llama: integer version of a llama2.c model, split the way NetSilcon-RV96 runs it.

  96 lanes (NPU tiles, int8 x int8 -> 24-bit sum -> rounded shift -> clamp to int8):
      q|k|v, wo, w1|w3, w2, classifier
  RISC-V firmware (RV32I: adds, shifts, software multiply / divide, small tables):
      RMSNorm, RoPE, attention scores, softmax, weighted sum of values, SiLU gate, residual adds,
      argmax

Every quantity is an integer with a power-of-two scale, so the firmware needs no floating point:
    residual x       int32, real = x / 2^RX
    normalised xn    int8,  real = xn / 2^XN        (RMSNorm without its gain; the gain g is folded
                                                      into the next matrix's weights)
    matrix outputs   int8,  real = y / 2^E[name]     (E chosen by calibration on real prompts)
    weights          int8,  real = w / 2^EW[name]    (per matrix, the largest power of two that fits)
The NPU shift for a matrix is then s = XN + EW - E (inputs xn) or Ein + EW - E (other inputs).
RoPE: cos / sin as Q14 int16 tables. Softmax: exp(-d) from a 256-entry Q15 table, d in 1/16 steps.
SiLU: a 256-entry table indexed by the int8 h1. Divisions (RMSNorm, softmax) are integer divisions.
This file is the bit-exact reference the firmware must reproduce.
"""
import numpy as np
import l2c

ACC_LIMIT = 1 << 23
RX = 12              # residual: 12 fraction bits
XN = 5               # normalised input: 1.0 = 32 (int8 covers +-3.97)
Q14 = 1 << 14
EXP_STEP = 16        # softmax table: d in 1/16 steps, 256 entries cover d = 0 .. 16
EXP_LUT = np.array([int(round(np.exp(-i / EXP_STEP) * 32767)) for i in range(256)], dtype=np.int64)


def rshift_round(a, s):
    """the NPU's rounding: (a + 2^(s-1)) >> s, arithmetic"""
    a = np.asarray(a, dtype=np.int64)
    return (a + ((1 << (s - 1)) if s > 0 else 0)) >> s if s >= 0 else a << (-s)


def div_round(num, den):
    """round(num / den), halves away from zero, den > 0 (the firmware's divide)"""
    num = np.asarray(num, dtype=np.int64)
    return np.where(num >= 0, (num + den // 2) // den, -((-num + den // 2) // den))


def pow2_weight_exp(w):
    """largest e with round(max|w| * 2^e) <= 127"""
    m = float(np.abs(w).max())
    e = 0
    while round(m * 2 ** (e + 1)) <= 127: e += 1
    while round(m * 2 ** e) > 127: e -= 1
    return e


def isqrt(n):
    """floor(sqrt(n)) for n >= 0, bit by bit (as the firmware does)"""
    n = int(n); r, b = 0, 1 << 30
    while b > n: b >>= 2
    while b:
        if n >= r + b: n -= r + b; r = (r >> 1) + b
        else: r >>= 1
        b >>= 2
    return r


class Int8Model:
    def __init__(self, c, W, E, seq_len=128):
        """E: output exponents per matrix kind {'qkv','att','wo','w13','gate','w2','cls'}"""
        self.c, self.E = c, dict(E)
        self.seq_len = min(seq_len, c.seq_len)
        L = c.n_layers
        self.Wq, self.EW = {}, {}

        def q(name, m):
            e = pow2_weight_exp(m)
            self.Wq[name] = np.clip(np.round(m * 2.0 ** e), -127, 127).astype(np.int64)
            self.EW[name] = e
        for l in range(L):
            g1, g2 = W["rms_att"][l], W["rms_ffn"][l]
            q(("qkv", l), np.concatenate([W["wq"][l], W["wk"][l], W["wv"][l]]) * g1[None, :])
            q(("wo", l), W["wo"][l])
            q(("w13", l), np.concatenate([W["w1"][l], W["w3"][l]]) * g2[None, :])
            q(("w2", l), W["w2"][l])
        q(("cls",), W["cls"] * W["rms_final"][None, :])
        self.tok = np.round(W["tok"] * 2 ** RX).astype(np.int64)          # embedding row = residual start
        hs = c.head_size
        self.cos = np.zeros((self.seq_len, hs // 2), dtype=np.int64); self.sin = np.zeros_like(self.cos)
        for p in range(self.seq_len):
            for j in range(hs // 2):
                th = p * 10000.0 ** (-(2 * j) / hs)
                self.cos[p, j] = int(round(np.cos(th) * Q14)); self.sin[p, j] = int(round(np.sin(th) * Q14))
        # SiLU table: h1 (int8, scale 2^E_w1) -> silu(h1) as Q(E_gate_in) int16
        e1 = self.E["w13"]
        self.silu = np.array([int(round((v / 2 ** e1) / (1 + np.exp(-v / 2 ** e1)) * 2 ** e1))
                              for v in range(-128, 128)], dtype=np.int64)
        e = self.E["qkv"]
        self.F = int(round(EXP_STEP * 2 ** 16 / (2 ** (2 * e) * np.sqrt(c.head_size))))
        self.dlim = -(-(256 << 16) // self.F)                    # diff >= dlim -> table index 255
        assert self.E["att"] >= e and self.seq_len <= 256
        assert np.abs(self.tok).max() < 1 << 15, "embedding must fit int16"
        self.reset()

    def reset(self):
        c = self.c
        self.kc = np.zeros((c.n_layers, self.seq_len, c.kv_dim), dtype=np.int64)
        self.vc = np.zeros_like(self.kc)

    # ------------------------------------------------------------------ the pieces
    def npu(self, name, xq, e_in, e_out):
        """one matrix on the lanes: int8 in, int8 out. Also returns the largest |sum| (24-bit check)."""
        w = self.Wq[name]
        acc = w @ np.asarray(xq, dtype=np.int64)
        s = e_in + self.EW[name] - e_out
        assert np.abs(acc).max() < ACC_LIMIT, (name, int(np.abs(acc).max()))
        assert s >= 0, (name, s)
        return np.clip(rshift_round(acc, s), -128, 127)

    def norm(self, x):
        """RMSNorm without gain, 32-bit safe: xs = x >> 6, ms = sum(xs^2) / dim, r = isqrt(ms) << 6,
        xn = clamp(round(x * 2^XN / r))"""
        xs = x >> 6
        ms = int((xs * xs).sum()) // self.c.dim
        assert ms < 1 << 31
        r = max(isqrt(ms), 1) << 6
        return np.clip(div_round(x * (1 << XN), r), -127, 127)

    def rope(self, v, pos):
        hs = self.c.head_size; out = v.copy()
        for i in range(0, len(v), 2):
            j = (i % hs) // 2
            a, b = int(v[i]), int(v[i + 1]); c_, s_ = int(self.cos[pos, j]), int(self.sin[pos, j])
            out[i] = (a * c_ - b * s_ + (1 << 13)) >> 14
            out[i + 1] = (a * s_ + b * c_ + (1 << 13)) >> 14
        return np.clip(out, -128, 127)

    def attention(self, l, q, pos):
        c, hs, e = self.c, self.c.head_size, self.E["qkv"]
        # score real = dot / (2^(2e) * sqrt(hs)); table index = score_diff_real * 16
        F = self.F
        out = np.zeros(c.dim, dtype=np.int64)
        for h in range(c.n_heads):
            kh = h // c.kv_mul
            qh = q[h * hs:(h + 1) * hs]
            K = self.kc[l, :pos + 1, kh * hs:(kh + 1) * hs]; V = self.vc[l, :pos + 1, kh * hs:(kh + 1) * hs]
            s = K @ qh
            diff = s.max() - s
            d = np.where(diff >= self.dlim, 255, (diff * F) >> 16)
            p = EXP_LUT[np.minimum(d, 255)]
            tot = int(p.sum())
            acc = p @ V                                          # scale 2^(15 + e), < 2^31 for <= 256 positions
            ea = self.E["att"] - e                               # output exponent change (>= 0)
            o = div_round(acc, tot >> ea)
            out[h * hs:(h + 1) * hs] = np.clip(o, -128, 127)
        return out

    def forward(self, tok, pos):
        c, E = self.c, self.E
        x = self.tok[tok].copy()
        d, kv = c.dim, c.kv_dim
        for l in range(c.n_layers):
            y = self.npu(("qkv", l), self.norm(x), XN, E["qkv"])
            q, k, v = y[:d], y[d:d + kv], y[d + kv:]
            q = self.rope(q, pos); k = self.rope(k, pos)
            self.kc[l, pos] = k; self.vc[l, pos] = v
            att = self.attention(l, q, pos)
            o = self.npu(("wo", l), att, E["att"], E["wo"])
            x = x + (o << (RX - E["wo"]) if RX >= E["wo"] else rshift_round(o, E["wo"] - RX))
            h = self.npu(("w13", l), self.norm(x), XN, E["w13"])
            h1, h3 = h[:c.hidden_dim], h[c.hidden_dim:]
            gate = self.silu[h1 + 128] * h3                      # scale 2^(2 E_w13)
            gq = np.clip(rshift_round(gate, 2 * E["w13"] - E["gate"]), -128, 127)
            o = self.npu(("w2", l), gq, E["gate"], E["w2"])
            x = x + (o << (RX - E["w2"]) if RX >= E["w2"] else rshift_round(o, E["w2"] - RX))
        return self.npu(("cls",), self.norm(x), XN, E["cls"])


def generate(model, tokens, steps, tok=None):
    model.reset()
    out, text = list(tokens), b""
    for pos in range(min(steps, model.seq_len)):
        logits = model.forward(out[pos], pos)
        if pos + 1 < len(out):
            continue
        nxt = int(np.argmax(logits))
        if nxt == 1:
            break
        if tok is not None:
            text += tok.decode(out[pos], nxt)
        out.append(nxt)
    return out, text.decode("utf-8", "replace")


def calibrate(c, W, prompts, steps=100, headroom=0.9999):
    """Run the float model on real prompts, record the size of every intermediate and choose
    output exponents so that 99.99 % of values fit int8."""
    rec = {k: [] for k in ("qkv", "att", "wo", "w13", "gate", "w2", "cls")}
    fm = l2c.FloatModel(c, W)
    orig = fm.forward

    def hooked(tok, pos):
        Wd, hs = fm.W, c.head_size
        x = Wd["tok"][tok].copy()
        for l in range(c.n_layers):
            xb = l2c.rmsnorm(x, Wd["rms_att"][l])
            q = Wd["wq"][l] @ xb; k = Wd["wk"][l] @ xb; v = Wd["wv"][l] @ xb
            rec["qkv"] += [np.abs(np.concatenate([q, k, v]))]
            q = l2c.rope(q, pos, hs); k = l2c.rope(k, pos, hs)
            fm.kc[l, pos] = k; fm.vc[l, pos] = v
            out = np.zeros(c.dim, dtype=np.float32)
            for h in range(c.n_heads):
                kh = h // c.kv_mul
                a = fm.kc[l, :pos + 1, kh * hs:(kh + 1) * hs] @ q[h * hs:(h + 1) * hs] / np.sqrt(hs)
                a = np.exp(a - a.max()); a /= a.sum()
                out[h * hs:(h + 1) * hs] = a @ fm.vc[l, :pos + 1, kh * hs:(kh + 1) * hs]
            rec["att"] += [np.abs(out)]
            o = Wd["wo"][l] @ out; rec["wo"] += [np.abs(o)]; x = x + o
            xb = l2c.rmsnorm(x, Wd["rms_ffn"][l])
            h1 = Wd["w1"][l] @ xb; h3 = Wd["w3"][l] @ xb; rec["w13"] += [np.abs(np.concatenate([h1, h3]))]
            g = h1 / (1 + np.exp(-h1)) * h3; rec["gate"] += [np.abs(g)]
            o = Wd["w2"][l] @ g; rec["w2"] += [np.abs(o)]; x = x + o
        z = Wd["cls"] @ l2c.rmsnorm(x, Wd["rms_final"]); rec["cls"] += [np.abs(z)]
        return z
    fm.forward = hooked
    for p in prompts:
        l2c.generate(fm, p, steps)
    E = {}
    for k, v in rec.items():
        top = float(np.quantile(np.concatenate(v), headroom))
        e = 0
        while top * 2 ** (e + 1) <= 127: e += 1
        while top * 2 ** e > 127 and e > -8: e -= 1
        E[k] = e
    return E


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 2:
        c, W = l2c.load_model(sys.argv[1]); t = l2c.Tokenizer(sys.argv[2], c.vocab_size)
    else:
        c, W = l2c.random_model(); t = None
    prompts = [[1]] if t is None else [t.encode(s) for s in ("Once upon a time", "Lily", "The cat", "One day")]
    E = calibrate(c, W, prompts, 60)
    m = Int8Model(c, W, E)
    print("exponents", E, "| weight exponents", sorted(set(m.EW.values())))
    for p in prompts[:4]:
        fi, ft = l2c.generate(l2c.FloatModel(c, W), p, 120, t)
        qi, qt = generate(m, p, 120, t)
        same = next((i for i, (a, b) in enumerate(zip(fi, qi)) if a != b), min(len(fi), len(qi)))
        print(f"--- prompt ids {p[:6]}: float and int8 agree for the first {same - len(p)} generated tokens")
        if t:
            print("float:", ft[:300].replace("\n", " | ")); print("int8 :", qt[:300].replace("\n", " | "))
