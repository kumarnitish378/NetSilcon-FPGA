"""
NetSilcon-RV96: bit-exact Python reference.

The chip = a small RISC-V controller (PicoRV32) + a 96-lane int8 MAC array (the NPU).
The NPU has ONE operation, the "tile":

    for lane j in 0..95:
        acc_j = bias_j + sum_{i < n_in} x[x_addr + i] * w[w_base + 2 + i][j]      (24-bit)
    for k < n_out:  act[y_addr + k] = requant(acc_k, shift, relu)

    bias_j = signed(w[w_base + 1][j]) * 256 + unsigned(w[w_base][j])
    requant(a, s, relu): a = max(a, 0) if relu;  y = (a + 2^(s-1)) >> s;  clamp 0..127 (relu) or -128..127

The firmware turns any int8 MLP into a list of tiles (96 outputs each), so the network shape
comes from the uploaded model, not from the hardware. Same neuron maths as NetSilcon-64x6 and
NetSilcon-LM-0, so their models run unchanged.

Model stream (what the host sends after the 'L' command), little endian:
    'R' 'V' version=1 kind(0 MLP, 1 LM) n_layers
    per layer: n_in u16, n_out u16, shift u8, relu u8
    LM only:   V u8, ctx u8, emb u8, then V*emb embedding bytes (0..127)
    per layer: bias low bytes (n_out), bias high bytes (n_out), then for every input i the
               column W[:, i] (n_out bytes)     -> "rows", one row = one weight-RAM address
    CRC-32 (zlib) of everything above, u32

Version 2 (weights in the 8 MB SDRAM, kinds 2 MLP and 3 LM; layers up to 1024 wide):
    'R' 'V' version=2 kind n_layers, the same layer list (and LM header + embedding), then the
    SDRAM image: for each layer, each tile of 96 outputs, each chunk of up to 510 inputs:
        bias low row, bias high row (zero rows for chunks after the first), one row per input;
        every row is 96 bytes (lane j = output lane0 + j, unused lanes 0)
    CRC-32 of everything above. The firmware copies a chunk's rows into the lanes just before
    running it; chunks after the first add to the sums (NPU "keep"), all but the last keep the
    sums without writing them ("no_drain"). Activations ping-pong between bytes 0 and 1024.
"""
import json, os, struct, zlib
import numpy as np

LANES = 96
W_DEPTH = 512                 # weight RAM words per lane
ACT_BYTES = 2048
ACC_BITS = 24
X_REGION = (0, 1024)          # inputs (LM: sliding window)
PING, PONG = 1024, 1536       # hidden activations, 512 bytes each
MAX_WIDTH = 512
MAX_LAYERS = 16
CHUNK = 510                   # version 2: inputs per tile chunk
MAX_W2 = 1024                 # version 2: layer width
A_BUF, B_BUF = 0, 1024        # version 2 activation buffers
SD_BYTES = 8 << 20

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.normpath(os.path.join(HERE, "..", ".."))       # NetSilcon-Models/


class Model:
    """W[l]: (n_out, n_in) int8, B[l]: (n_out,) int16, S[l]: shift, R[l]: relu flag."""

    def __init__(self, W, B, S, R=None, name="model", E=None, alphabet=None, ctx=None, big=False):
        self.W = [np.asarray(w, dtype=np.int64) for w in W]
        self.B = [np.asarray(b, dtype=np.int64) for b in B]
        self.S = [int(s) for s in S]
        n = len(self.W)
        self.R = [int(r) for r in R] if R is not None else [1] * (n - 1) + [0]
        self.name = name
        self.E = None if E is None else np.asarray(E, dtype=np.int64)
        self.alphabet, self.ctx = alphabet, ctx
        self.big = big
        wmax, imax = (MAX_W2, MAX_W2) if big else (MAX_WIDTH, W_DEPTH - 2)
        assert 1 <= n <= MAX_LAYERS
        for l in range(n):
            no, ni = self.W[l].shape
            assert self.B[l].shape == (no,)
            assert -128 <= self.W[l].min() and self.W[l].max() <= 127
            assert -32768 <= self.B[l].min() and self.B[l].max() <= 32767
            assert 0 <= self.S[l] <= 23
            assert 1 <= no <= wmax and 1 <= ni <= imax
            if l: assert ni == self.W[l - 1].shape[0], "layer sizes do not chain"
        if self.E is not None:
            assert self.E.min() >= 0 and self.E.max() <= 127
            assert self.E.shape[1] * ctx == self.W[0].shape[1]
            assert self.E.shape[1] * ctx + (0 if big else 8) <= X_REGION[1]
            assert self.E.size <= 1024 and self.E.shape[0] <= 64 and ctx <= 64
        if big:
            assert self.sd_rows() * 96 <= SD_BYTES, "model larger than the 8 MB SDRAM"

    @property
    def shape(self):
        return [self.W[0].shape[1]] + [w.shape[0] for w in self.W]

    @property
    def kind(self):
        return (0 if self.E is None else 1) + (2 if self.big else 0)

    @property
    def n_params(self):
        return int(sum(w.size + b.size for w, b in zip(self.W, self.B)))

    # ------------------------------------------------------------------ version 2 plan
    def plan2(self):
        """[(layer, tile, chunk, first_row, n_inputs, input_offset, lane0, n_out, keep, no_drain)]"""
        out, row = [], 0
        for l, w in enumerate(self.W):
            no, ni = w.shape
            for t in range((no + LANES - 1) // LANES):
                for c, d in enumerate(range(0, ni, CHUNK)):
                    ln = min(CHUNK, ni - d)
                    out.append((l, t, c, row, ln, d, t * LANES, min(LANES, no - t * LANES), c > 0, d + ln < ni))
                    row += ln + 2
        return out, row

    def sd_rows(self):
        return self.plan2()[1]

    def sd_image(self):
        tiles, rows = self.plan2()
        img = np.zeros((rows, LANES), dtype=np.uint8)
        for (l, t, c, r0, ln, d, lane0, no, keep, nd) in tiles:
            if c == 0:
                b = self.B[l][lane0:lane0 + no] & 0xFFFF
                img[r0, :no] = b & 0xFF
                img[r0 + 1, :no] = b >> 8
            img[r0 + 2:r0 + 2 + ln, :no] = (self.W[l][lane0:lane0 + no, d:d + ln].T) & 0xFF
        return img

    # ------------------------------------------------------------------ reference maths
    def forward(self, X):
        a = np.asarray(X, dtype=np.int64)
        if a.ndim == 1: a = a[None, :]
        for l in range(len(self.W)):
            acc = a @ self.W[l].T + self.B[l]
            assert np.abs(acc).max() < (1 << (ACC_BITS - 1)), "24-bit accumulator overflow"
            if self.R[l]: acc = np.maximum(acc, 0)
            s = self.S[l]
            y = (acc + ((1 << (s - 1)) if s else 0)) >> s
            a = np.clip(y, 0, 127) if self.R[l] else np.clip(y, -128, 127)
        return a

    def lm_inputs(self, ctx):
        return self.E[np.asarray(ctx)].reshape(-1)

    def generate(self, prompt_ids, ctx, max_chars=63, stop=0):
        """Same as NetSilcon-LM-0: push the prompt, then greedy argmax (first on ties)."""
        ctx = list(ctx)
        for c in prompt_ids:
            ctx = ctx[1:] + [c]
        out = []
        for _ in range(max_chars):
            y = self.forward(self.lm_inputs(ctx))[0]
            c = int(np.argmax(y))
            out.append(c); ctx = ctx[1:] + [c]
            if c == stop: break
        return out, ctx

    # ------------------------------------------------------------------ tile plan
    def plan(self):
        """[(layer, tile, w_base, n_in, n_out, lane0)] and the number of weight words used."""
        tiles, base = [], 0
        for l, w in enumerate(self.W):
            no, ni = w.shape
            for t in range((no + LANES - 1) // LANES):
                tiles.append((l, t, base, ni, min(LANES, no - t * LANES), t * LANES))
                base += ni + 2
        return tiles, base

    def fits(self):
        return self.plan()[1] <= W_DEPTH

    # ------------------------------------------------------------------ wire stream
    def stream(self):
        out = bytearray(b"RV" + bytes([2 if self.big else 1, self.kind, len(self.W)]))
        for l, w in enumerate(self.W):
            no, ni = w.shape
            out += struct.pack("<HHBB", ni, no, self.S[l], self.R[l])
        if self.E is not None:
            V, emb = self.E.shape
            out += bytes([V, self.ctx, emb]) + self.E.astype(np.uint8).tobytes()
        if self.big:
            out += self.sd_image().tobytes()
            return bytes(out) + struct.pack("<I", zlib.crc32(bytes(out)) & 0xFFFFFFFF)
        for l, w in enumerate(self.W):
            b = self.B[l] & 0xFFFF
            out += (b & 0xFF).astype(np.uint8).tobytes() + (b >> 8).astype(np.uint8).tobytes()
            out += (w.T & 0xFF).astype(np.uint8).tobytes()          # column i = W[:, i]
        return bytes(out) + struct.pack("<I", zlib.crc32(bytes(out)) & 0xFFFFFFFF)

    def crc32(self):
        return struct.unpack("<I", self.stream()[-4:])[0]


# ---------------------------------------------------------------------- hardware emulator
def sx(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def requant(acc, s, relu):
    a = max(acc, 0) if relu else acc
    y = (a + ((1 << (s - 1)) if s else 0)) >> s
    return min(max(y, 0), 127) if relu else min(max(y, -128), 127)


class Npu:
    """Cycle-free model of the NPU tile op on the real memories (weight RAM, act RAM)."""

    def __init__(self):
        self.w = np.zeros((W_DEPTH, LANES), dtype=np.int64)   # unsigned bytes
        self.act = np.zeros(ACT_BYTES, dtype=np.int64)        # unsigned bytes

    acc = np.zeros(LANES, dtype=np.int64)        # the 96 sums, kept between tiles (keep / no_drain)

    def tile(self, w_base, n_in, x_addr, y_addr, n_out, shift, relu, keep=False, no_drain=False):
        lo = self.w[w_base % W_DEPTH]
        hi = np.where(self.w[(w_base + 1) % W_DEPTH] > 127, self.w[(w_base + 1) % W_DEPTH] - 256,
                      self.w[(w_base + 1) % W_DEPTH])
        acc = hi * 256 + lo + (self.acc if keep else 0)
        for i in range(n_in):
            x = sx(int(self.act[(x_addr + i) % ACT_BYTES]), 8)
            wr = self.w[(w_base + 2 + i) % W_DEPTH]
            acc = acc + x * np.where(wr > 127, wr - 256, wr)
        self.acc = np.array([sx(int(v), ACC_BITS) for v in acc], dtype=np.int64)   # 24-bit registers
        if no_drain:
            return
        for k in range(n_out):
            self.act[(y_addr + k) % ACT_BYTES] = requant(sx(int(acc[k]), ACC_BITS), shift, relu) & 0xFF

    # --- what the firmware does, written in Python (the C version must give the same bytes)
    def load(self, m):
        tiles, used = m.plan()
        assert used <= W_DEPTH
        for (l, t, base, ni, no, lane0) in tiles:
            b = m.B[l][lane0:lane0 + no] & 0xFFFF
            self.w[base, :no] = b & 0xFF
            self.w[base + 1, :no] = b >> 8
            self.w[base + 2:base + 2 + ni, :no] = (m.W[l][lane0:lane0 + no, :].T) & 0xFF
        return tiles

    def run(self, m, x, x_addr=0):
        tiles = m.plan()[0]
        for i, v in enumerate(x):
            self.act[(x_addr + i) % ACT_BYTES] = int(v) & 0xFF
        src, n = x_addr, len(m.W)
        for l in range(n):
            dst = PING if l % 2 == 0 else PONG
            for (tl, t, base, ni, no, lane0) in tiles:
                if tl == l:
                    self.tile(base, ni, src, dst + lane0, no, m.S[l], m.R[l])
            src = dst
        no = m.W[-1].shape[0]
        return [sx(int(v), 8) for v in self.act[src:src + no]]


    # --- version 2, as firmware/main.c run_net2(): weights come from the SDRAM image
    def run2(self, m, x, img=None):
        img = m.sd_image() if img is None else img
        tiles = m.plan2()[0]
        for i, v in enumerate(x):
            self.act[A_BUF + i] = int(v) & 0xFF
        src = A_BUF
        for l in range(len(m.W)):
            dst = A_BUF if l & 1 else B_BUF
            for (tl, t, c, r0, ln, d, lane0, no, keep, nd) in tiles:
                if tl != l: continue
                self.w[:ln + 2] = img[r0:r0 + ln + 2]                      # the copy engine
                self.tile(0, ln, src + d, dst + lane0, no, m.S[l], m.R[l], keep, nd)
            src = dst
        no = m.W[-1].shape[0]
        return [sx(int(v), 8) for v in self.act[src:src + no]]


# ---------------------------------------------------------------------- loaders
def from_ns64(path):
    d = json.load(open(path))
    return Model(d["weights"], d["biases"], d["shifts"], name=d["name"]), d


def from_lm(path, big=False):
    d = json.load(open(path))
    return Model(d["weights"], d["biases"], d["shifts"], name=d["name"], E=d["embedding"],
                 alphabet=d["alphabet"], ctx=d["ctx"], big=big), d


def lm1():
    """NetSilcon-LM-1 (1.6 M parameters), a version-2 model: weights in the SDRAM."""
    return from_lm(os.path.join(MODELS, "NetSilcon-LM-1", "models", "lm1", "lm1.json"), big=True)


def wide96(seed=96):
    """Synthetic model that uses all 96 lanes and needs tiling: 24 -> 96 -> 160 -> 64 -> 12."""
    rng = np.random.default_rng(seed)
    sh = [24, 96, 160, 64, 12]
    W = [rng.integers(-128, 128, (sh[l + 1], sh[l])) for l in range(4)]
    B = [rng.integers(-32768, 32768, sh[l + 1]) for l in range(4)]
    m = Model(W, B, [10, 9, 9, 8], name="wide96")
    return m


def auto_shifts(W, B, R, X):
    """Per layer the smallest shift that keeps 99.9 % of the outputs within 0..127 or -128..127."""
    S, a = [], np.asarray(X, dtype=np.int64)
    for l in range(len(W)):
        acc = a @ W[l].T + B[l]
        if R[l]: acc = np.maximum(acc, 0)
        q = int(np.quantile(np.abs(acc), 0.999))
        s_ = 0
        while (q + (1 << s_ >> 1)) >> s_ > 120 and s_ < 23: s_ += 1
        S.append(s_)
        y = (acc + ((1 << (s_ - 1)) if s_ else 0)) >> s_
        a = np.clip(y, 0, 127) if R[l] else np.clip(y, -128, 127)
    return S


def big_random(shape, seed=2, name=None, wmax=24):
    """Random version-2 test model (weights in the SDRAM). Weights within +-wmax keep the
    24-bit sums in range for 1024 inputs of up to 127."""
    rng = np.random.default_rng(seed)
    n = len(shape) - 1
    W = [rng.integers(-wmax, wmax + 1, (shape[l + 1], shape[l])) for l in range(n)]
    B = [rng.integers(-2000, 2001, shape[l + 1]) for l in range(n)]
    R = [1] * (n - 1) + [0]
    S = auto_shifts(W, B, R, rng.integers(-128, 128, (64, shape[0])))
    return Model(W, B, S, R, name=name or "big" + "-".join(map(str, shape)), big=True)


def as_big(m):
    """The same model as a version-2 (SDRAM) model."""
    return Model(m.W, m.B, m.S, m.R, name=m.name + "-sd", E=m.E, alphabet=m.alphabet, ctx=m.ctx, big=True)


def std_models():
    """The models the tests use, with their source."""
    out = []
    for n in ["rover", "maze", "pump_health", "synthetic", "stress"]:
        m, d = from_ns64(os.path.join(MODELS, "NetSilcon-64x6", "models", n, n + ".json"))
        out.append((m, d))
    m, d = from_lm(os.path.join(MODELS, "NetSilcon-LM-0", "models", "pump", "pump.json"))
    out.append((m, d))
    out.append((wide96(), None))
    return out


def encode(m, text):
    return [m.alphabet.index(c) for c in text]


def decode(m, ids):
    return "".join(m.alphabet[i] for i in ids)


if __name__ == "__main__":
    rng = np.random.default_rng(1)
    for m, d in std_models():
        tiles, used = m.plan()
        npu = Npu(); npu.load(m)
        if d and "test_vectors" in d:
            X = [v["x"] for v in d["test_vectors"]]; Y = [v["y"] for v in d["test_vectors"]]
            src = "64x6 golden vectors"
        elif m.kind:
            ctxs = rng.integers(0, len(m.alphabet), (200, m.ctx))
            X = [m.lm_inputs(c) for c in ctxs]; Y = None
            src = "random contexts"
        else:
            X = rng.integers(-128, 128, (200, m.shape[0])); Y = None
            src = "random inputs"
        ref = m.forward(np.array(X))
        if Y is not None:
            assert (ref == np.array(Y)).all(), m.name + ": forward() differs from the golden vectors"
        bad = sum(npu.run(m, x) != list(r) for x, r in zip(X, ref))
        print(f"{m.name:12s} shape {m.shape}  tiles {len(tiles):2d}  weight words {used}/{W_DEPTH}  "
              f"stream {len(m.stream())} B  CRC-32 {m.crc32():08X}  emulator vs reference: "
              f"{len(X)} vectors ({src}), {bad} mismatches")
        assert bad == 0
    for m in [big_random([700, 200, 130, 10], 3), big_random([1024, 1024, 1024, 256], 4), as_big(std_models()[0][0])]:
        npu = Npu(); X = rng.integers(-128, 128, (20, m.shape[0])); ref = m.forward(X)
        bad = sum(npu.run2(m, x) != list(r) for x, r in zip(X, ref))
        print(f"{m.name:22s} v2 shape {m.shape}  {m.n_params:,} parameters  SDRAM rows {m.sd_rows()} "
              f"({m.sd_rows() * 96 / 1024:.0f} KB)  shifts {m.S}  run2 vs reference: 20 vectors, {bad} mismatches")
        assert bad == 0
