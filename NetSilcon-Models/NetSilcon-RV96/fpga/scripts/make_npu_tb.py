"""Random-tile test of the NPU alone: random weight RAM, random act RAM, random tiles
(including address wrap, n_in up to 510, every shift, relu on and off, and chunked sums:
no_drain tiles that keep their sums and keep tiles that add to them). Expected bytes come
from rv96.Npu. Writes fpga/tb/npu_*.mem; tb_npu.v compares and checks the clock count."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "python"))
import rv96

N_TILES = int(sys.argv[1]) if len(sys.argv) > 1 else 300
rng = np.random.default_rng(7)
npu = rv96.Npu()
npu.w[:] = rng.integers(0, 256, npu.w.shape)
npu.act[:] = rng.integers(0, 256, npu.act.shape)
out = os.path.join(HERE, "..", "tb")
with open(os.path.join(out, "npu_w.mem"), "w") as f:          # word = bank b, addr a
    for b in range(24):
        for a in range(rv96.W_DEPTH):
            v = sum(int(npu.w[a, 4 * b + k]) << (8 * k) for k in range(4))
            f.write(f"{v:08x}\n")
with open(os.path.join(out, "npu_act.mem"), "w") as f:
    f.writelines(f"{int(v):02x}\n" for v in npu.act)
tiles, exp, prev_nd = [], [], 0
for k in range(N_TILES):
    if k < 4:            # fixed corner cases: shortest, longest, full lanes, wrap-around
        wb, ni, xa, ya, no, sh, rl = [(0, 1, 0, 100, 1, 0, 0), (0, 510, 1500, 3, 96, 23, 1),
                                       (500, 40, 2040, 2030, 96, 9, 0), (511, 3, 7, 2047, 5, 1, 1)][k]
    else:
        ni = int(rng.choice([1, 2, 16, 64, 96, 160, 256, int(rng.integers(1, 511))]))
        wb = int(rng.integers(0, 512)); xa = int(rng.integers(0, 2048)); ya = int(rng.integers(0, 2048))
        no = int(rng.integers(1, 97)); sh = int(rng.integers(0, 24)); rl = int(rng.integers(0, 2))
    kp = int(k >= 4 and (prev_nd or rng.random() < 0.1))
    nd = int(k >= 4 and rng.random() < 0.25)
    prev_nd = nd
    npu.tile(wb, ni, xa, ya, no, sh, rl, bool(kp), bool(nd))
    tiles.append((wb, ni, xa, ya, no, sh, rl, kp, nd))
    if not nd:
        exp += [int(npu.act[(ya + i) % 2048]) for i in range(no)]
with open(os.path.join(out, "npu_tiles.mem"), "w") as f:      # 9+10+11+11+7+5+1+1+1 = 56 bits
    for (wb, ni, xa, ya, no, sh, rl, kp, nd) in tiles:
        v = wb | ni << 9 | xa << 19 | ya << 30 | no << 41 | sh << 48 | rl << 53 | kp << 54 | nd << 55
        f.write(f"{v:014x}\n")
with open(os.path.join(out, "npu_exp.mem"), "w") as f:
    f.writelines(f"{v:02x}\n" for v in exp)
with open(os.path.join(out, "npu_n.vh"), "w") as f:
    f.write(f"localparam N_TILES = {N_TILES};\nlocalparam N_EXP = {len(exp)};\n")
print(f"{N_TILES} tiles, {len(exp)} expected bytes")
