"""Board debug for the llama path: upload stories260K, read the SDRAM image back, dump one token."""
import os, sys, struct, time, zlib
import numpy as np
import rv96, protocol as P
from rv96_host import Link
sys.path.insert(0, os.path.join(rv96.MODELS, "NetSilcon-Llama", "python"))
import l2c_rv96 as LR, l2c_int8 as Q

m, tok = LR.stories260k(os.path.join(rv96.MODELS, "NetSilcon-Llama", "models"))
L = Link(sys.argv[1] if len(sys.argv) > 1 else "COM7", print)
print("info", L.info())
st, crc, kb, dt = L.load(LR.stream(m)); print("upload", st, hex(crc), kb, f"{dt:.0f} s")
img = LR.sd_image(m)
g = L.cmd(P.cmd_sdcrc(len(img)), 6, secs=60)
print("SDRAM read-back CRC", bytes(g[1:5][::-1]).hex(), "expected", f"{zlib.crc32(img) & 0xFFFFFFFF:08x}")
for n in (len(m.tok.tobytes()) // 4, 4096, 65536 + 8192):        # parts: embedding, rope, start of weights
    g = L.cmd(P.cmd_sdcrc(n), 6, secs=60)
    print(f"  first {n} B: board {bytes(g[1:5][::-1]).hex()} python {zlib.crc32(img[:n]) & 0xFFFFFFFF:08x}")
g = L.cmd(b"Z" + struct.pack("<H", 1), 1 + 4 * 61 + 1, secs=20)
raw = bytes(g)
v = [struct.unpack("<i", bytes(g[1 + 4 * i:5 + 4 * i]))[0] for i in range(61)] if len(g) > 200 else []
x = m.tok[1]; xn = m.norm(x.copy()); y = m.npu(("qkv", 0), xn, Q.XN, m.E["qkv"]); m.reset()
exp = [12345 * -678, 1000003 // 7, 1000] + x[:4].tolist() + xn[:4].tolist() + y[:8].tolist() + [int(np.argmax(m.forward(1, 0)))]
names = ["mul", "div", "isqrt"] + [f"x{i}" for i in range(4)] + [f"xn{i}" for i in range(4)] + [f"qkv{i}" for i in range(8)] + ["argmax"]
for n_, a, b in zip(names, v, exp):
    print(f"  {n_:7s} board {a:>10d}  python {b:>10d}  {'ok' if a == b else 'DIFFERENT'}")

# layer-0 checkpoints, Python side (same steps as Int8Model.forward)
m.reset(); c = m.c; E = m.E; d, kv = c.dim, c.kv_dim
x = m.tok[1].copy()
y = m.npu(("qkv", 0), m.norm(x), Q.XN, E["qkv"]); q, k, vv = y[:d], y[d:d + kv], y[d + kv:]
q = m.rope(q, 0); k = m.rope(k, 0); m.kc[0, 0] = k; m.vc[0, 0] = vv
att = m.attention(0, q, 0)
o = m.npu(("wo", 0), att, E["att"], E["wo"]); x = x + (o << (Q.RX - E["wo"]))
x1 = x.copy()
h = m.npu(("w13", 0), m.norm(x), Q.XN, E["w13"]); g_ = m.silu[h[:c.hidden_dim] + 128] * h[c.hidden_dim:]
gq = np.clip(Q.rshift_round(g_, 2 * E["w13"] - E["gate"]), -128, 127)
o = m.npu(("w2", 0), gq, E["gate"], E["w2"]); x = x + (o << (Q.RX - E["w2"]))
exp2 = att[:4].tolist() + vv[:4].tolist() + x1[:4].tolist() + x[:4].tolist()
names2 = [f"att{i}" for i in range(4)] + [f"v{i}" for i in range(4)] + [f"x_attn{i}" for i in range(4)] + [f"x_ffn{i}" for i in range(4)]
for n_, a, b in zip(names2, v[20:36], exp2):
    print(f"  {n_:7s} board {a:>10d}  python {b:>10d}  {'ok' if a == b else 'DIFFERENT'}")
print("SDRAM write-then-read errors (words):", v[36:38] if len(v) >= 38 else v[36:])

cfg_exp = [E[k] for k in LR.E_KEYS] + LR.shifts(m)[:5] + [c.hidden_dim, c.dim, c.kv_dim]
cfg_names = [f"E_{k}" for k in LR.E_KEYS] + [f"shift{i}" for i in range(5)] + ["hidden", "dim", "kv_dim"]
for n_, a, b in zip(cfg_names, v[38:53], cfg_exp):
    print(f"  {n_:7s} board {a:>10d}  python {b:>10d}  {'ok' if a == b else 'DIFFERENT'}")
x = x1.copy()
h = m.npu(("w13", 0), m.norm(x), Q.XN, E["w13"])
o = m.npu(("w2", 0), gq, E["gate"], E["w2"])
ffn = [int(h[0]), int(h[1]), int(h[c.hidden_dim]), int(h[c.hidden_dim + 1]), 2 * E["w13"] - E["gate"], int(gq[0]), int(gq[1]), int(o[0])]
for n_, a, b in zip(["h1_0", "h1_1", "h3_0", "h3_1", "gshift", "gate0", "gate1", "w2out0"], v[53:61], ffn):
    print(f"  {n_:7s} board {a:>10d}  python {b:>10d}  {'ok' if a == b else 'DIFFERENT'}")

