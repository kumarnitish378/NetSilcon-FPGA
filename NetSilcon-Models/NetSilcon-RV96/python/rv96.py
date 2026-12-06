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

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.normpath(os.path.join(HERE, "..", ".."))       # NetSilcon-Models/


class Model:
    """W[l]: (n_out, n_in) int8, B[l]: (n_out,) int16, S[l]: shift, R[l]: relu flag."""

    def __init__(self, W, B, S, R=None, name="model", E=None, alphabet=None, ctx=None):
        self.W = [np.asarray(w, dtype=np.int64) for w in W]
        self.B = [np.asarray(b, dtype=np.int64) for b in B]
        self.S = [int(s) for s in S]
        n = len(self.W)
        self.R = [int(r) for r in R] if R is not None else [1] * (n - 1) + [0]
        self.name = name
        self.E = None if E is None else np.asarray(E, dtype=np.int64)
        self.alphabet, self.ctx = alphabet, ctx
        assert 1 <= n <= MAX_LAYERS
        for l in range(n):
            no, ni = self.W[l].shape
            assert self.B[l].shape == (no,)
            assert -128 <= self.W[l].min() and self.W[l].max() <= 127
            assert -32768 <= self.B[l].min() and self.B[l].max() <= 32767
            assert 0 <= self.S[l] <= 23
            assert 1 <= no <= MAX_WIDTH and 1 <= ni <= W_DEPTH - 2
            if l: assert ni == self.W[l - 1].shape[0], "layer sizes do not chain"
        if self.E is not None:
            assert self.E.min() >= 0 and self.E.max() <= 127
            assert self.E.shape[1] * ctx == self.W[0].shape[1]
            assert self.E.shape[1] * ctx + 8 <= X_REGION[1]

    @property
    def shape(self):
        return [self.W[0].shape[1]] + [w.shape[0] for w in self.W]

    @property
    def kind(self):
        return 0 if self.E is None else 1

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
        out = bytearray(b"RV" + bytes([1, self.kind, len(self.W)]))
        for l, w in enumerate(self.W):
            no, ni = w.shape
            out += struct.pack("<HHBB", ni, no, self.S[l], self.R[l])
        if self.kind:
            V, emb = self.E.shape
            out += bytes([V, self.ctx, emb]) + self.E.astype(np.uint8).tobytes()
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

    def tile(self, w_base, n_in, x_addr, y_addr, n_out, shift, relu):
        lo = self.w[w_base % W_DEPTH]
        hi = np.where(self.w[(w_base + 1) % W_DEPTH] > 127, self.w[(w_base + 1) % W_DEPTH] - 256,
                      self.w[(w_base + 1) % W_DEPTH])
        acc = hi * 256 + lo
        for i in range(n_in):
            x = sx(int(self.act[(x_addr + i) % ACT_BYTES]), 8)
            wr = self.w[(w_base + 2 + i) % W_DEPTH]
            acc = acc + x * np.where(wr > 127, wr - 256, wr)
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


# ---------------------------------------------------------------------- loaders
def from_ns64(path):
    d = json.load(open(path))
    return Model(d["weights"], d["biases"], d["shifts"], name=d["name"]), d


def from_lm(path):
    d = json.load(open(path))
    return Model(d["weights"], d["biases"], d["shifts"], name=d["name"], E=d["embedding"],
                 alphabet=d["alphabet"], ctx=d["ctx"]), d


def wide96(seed=96):
    """Synthetic model that uses all 96 lanes and needs tiling: 24 -> 96 -> 160 -> 64 -> 12."""
    rng = np.random.default_rng(seed)
    sh = [24, 96, 160, 64, 12]
    W = [rng.integers(-128, 128, (sh[l + 1], sh[l])) for l in range(4)]
    B = [rng.integers(-32768, 32768, sh[l + 1]) for l in range(4)]
    m = Model(W, B, [10, 9, 9, 8], name="wide96")
    return m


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
