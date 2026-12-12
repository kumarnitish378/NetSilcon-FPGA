"""
NetSilcon-Llama -> NetSilcon-RV96: the model stream (version 3, kind 4) and the chip's token loop.
The firmware side is NetSilcon-RV96/firmware/llama.c (v3); the arithmetic is l2c_lane.LaneModel
(l2c_int8.Int8Model with attention, RoPE and the SiLU gate on the lanes).
"""
import struct, zlib
import numpy as np
import l2c_int8 as Q
import l2c_lane as LL

LANES = 96
E_KEYS = ("qkv", "att", "wo", "w13", "gate", "w2", "cls")


def shifts(m):
    E, EW, L = m.E, m.EW, m.c.n_layers
    s = []
    for l in range(L):
        s += [Q.XN + EW[("qkv", l)] - E["qkv"], E["att"] + EW[("wo", l)] - E["wo"],
              Q.XN + EW[("w13", l)] - E["w13"], E["gate"] + EW[("w2", l)] - E["w2"]]
    s.append(Q.XN + EW[("cls",)] - E["cls"])
    assert all(0 <= v <= 23 for v in s), s
    return s


def mat_rows(w):
    """weight rows of one matrix (n_out, n_in) for the lanes: per tile of 96 outputs,
    2 zero bias rows + one row per input, 96 bytes per row"""
    n_out, n_in = w.shape
    out = []
    for lane0 in range(0, n_out, LANES):
        n = min(LANES, n_out - lane0)
        t = np.zeros((n_in + 2, LANES), dtype=np.uint8)
        t[2:, :n] = (w[lane0:lane0 + n].T) & 0xFF
        out.append(t)
    return np.concatenate(out)


def sd_image(m):
    c = m.c
    emb = m.tok.astype("<i2").tobytes()
    rope = bytearray()
    for p in range(m.seq_len):
        row = bytearray()
        for j in range(c.head_size // 2):
            row += struct.pack("<hh", int(m.cos[p, j]), int(m.sin[p, j]))
        rope += row + bytes(32 - len(row))
    mats = []
    for l in range(c.n_layers):
        for k in ("qkv", "wo", "w13", "w2"):
            mats.append(mat_rows(m.Wq[(k, l)]))
    mats.append(mat_rows(m.Wq[("cls",)]))
    w = np.concatenate(mats).tobytes()
    assert len(emb) % 32 == 0 and len(rope) == 32 * m.seq_len and len(w) % 32 == 0
    return emb + bytes(rope) + w


def stream(m):
    c = m.c
    assert c.kv_dim == 32 and m.seq_len <= 256
    out = bytearray(b"RV" + bytes([3, 4, c.n_layers]))
    out += struct.pack("<BHBBHHBB", c.dim, c.hidden_dim, c.n_heads, c.n_kv_heads, c.vocab_size,
                       m.seq_len, Q.RX, Q.XN)
    out += bytes([m.E[k] & 0xFF for k in E_KEYS]) + bytes(shifts(m))
    out += bytes([m.SS, m.SV])
    assert len(m.off) == 1152 and m.off.max() < 256 and len(m.pq) <= 640
    out += m.silu.astype("<i2").tobytes() + m.exp16.astype("<u2").tobytes() + m.off.astype("u1").tobytes()
    out += struct.pack("<H", len(m.pq)) + m.pq.astype("<u2").tobytes()
    out += sd_image(m)
    return bytes(out) + struct.pack("<I", zlib.crc32(bytes(out)) & 0xFFFFFFFF)


def crc32(m):
    return zlib.crc32(stream(m)[:-4]) & 0xFFFFFFFF


def sd_kb(m):
    return ((len(sd_image(m)) // 32) + 31) >> 5


def chip_generate(m, ids, gen):
    """exactly firmware llama.c cmd_tokens: returns the new ids"""
    m.reset()
    out, n, new = list(ids), len(ids), []
    pos = 0
    while True:
        nxt = int(np.argmax(m.forward(out[pos], pos)))
        if pos + 1 < n:
            pos += 1; continue
        if gen == 0 or nxt == 1:
            break
        out.append(nxt); new.append(nxt)
        if len(new) == gen or pos + 1 == m.seq_len:
            break
        pos += 1
    return new


def stories260k(models_dir, seq_len=256):
    import l2c, os
    c, W = l2c.load_model(os.path.join(models_dir, "stories260K.bin"))
    t = l2c.Tokenizer(os.path.join(models_dir, "tok512.bin"), c.vocab_size)
    E = {'qkv': 3, 'att': 6, 'wo': 5, 'w13': 4, 'gate': 4, 'w2': 4, 'cls': 2}
    return LL.LaneRopeModel(c, W, E, seq_len=seq_len), t


if __name__ == "__main__":
    import sys, os
    m, t = stories260k(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "models"))
    s = stream(m)
    print(f"stream {len(s):,} bytes, SDRAM image {len(sd_image(m)):,} bytes ({sd_kb(m)} KB), CRC-32 {crc32(m):08X}, shifts {shifts(m)}")
    ids = t.encode("Once upon a time")
    new = chip_generate(m, ids, 40)
    text = b"".join(t.decode(([ids[-1]] + new)[i], tok) for i, tok in enumerate(new)).decode()
    print("Once upon a time" + text)
