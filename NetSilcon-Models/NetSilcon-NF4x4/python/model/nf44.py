"""
NetSilcon-NF4x4: a rewirable NEURON FABRIC. Bit-exact integer reference + compiler.
Every other script (generators, host tool, testbench files) imports this file.

Like an FPGA has CLBs and routing, the fabric has 16 NEURON BLOCKS (NB0..NB15) and a
programmable source select. An uploaded image sets the WIRING (architecture) and the
WEIGHTS (model) at run time: no new bitstream.

Neuron block = 4 neurons (4 int8 MAC lanes) + its own weight memory + requantizer.
  sources : up to 8 source groups of 4 values -> up to 32 inputs per neuron
            source id 0..15 = output of NB0..NB15, 16..19 = input group 0..3
            (inputs x[4g .. 4g+3]), 31 = zero
  wave    : 0..7. Wave w runs all its blocks at the same time; outputs of a wave are
            committed together when the wave ends. A block reading a block of the same or a
            later wave sees that block's value from the PREVIOUS inference -> recurrence.
  relu    : 1 -> ReLU and clamp 0..127 (hidden), 0 -> clamp -128..127 (output)
  shift   : 0..23
Outputs : 4 output groups, each = one NB (or 31 = zeros) -> y0..y15.
State   : NB outputs keep their value between inferences until a reset (command C7).

Neuron maths (identical to NetSilcon-6x4 / 64x6 / LM-0):
    acc = bias16 + sum_i x_i * w_i            int8 x int8, 24-bit signed accumulator
    relu: acc = max(acc, 0)
    v = (acc + 2^(s-1)) >> s                  arithmetic shift, no rounding constant for s = 0
    y = clamp(v, 0, 127) if relu else clamp(v, -128, 127)

IMAGE (2,308 bytes, then CRC-32 little endian on the wire):
    config : 16 x 8 bytes, NB k: 64-bit little-endian word
             bit 0 en | 3:1 wave | 6:4 nsrc-1 | 7 relu | 12:8 shift | 13+5k..17+5k src k (k = 0..7)
    global : 4 bytes LE: 4:0 out0 | 9:5 out1 | 14:10 out2 | 19:15 out3 | 22:20 n_waves-1
    weights: 16 NB x 34 words x 4 bytes (lane 0..3): word 0 bias low byte, word 1 bias high byte,
             word 2+i weight from input i (i = 0..31)
"""
import zlib
import numpy as np

NB, LANES, MAX_SRC, MAX_WAVES = 16, 4, 8, 8
MAX_IN = LANES * MAX_SRC                 # 32
WORDS = 2 + MAX_IN                       # 34 words per block
IN_GROUPS, N_X, N_Y = 4, 16, 16
SRC_IN0, SRC_ZERO = 16, 31
SHIFT_MAX, ACC_BITS = 23, 24
CFG_BYTES = NB * 8 + 4                   # 132
IMG_BYTES = CFG_BYTES + NB * WORDS * LANES   # 2,308


class Fabric:
    def __init__(self):
        self.en = np.zeros(NB, int); self.wave = np.zeros(NB, int); self.nsrc = np.ones(NB, int)
        self.relu = np.zeros(NB, int); self.shift = np.zeros(NB, int)
        self.src = np.full((NB, MAX_SRC), SRC_ZERO, int)
        self.W = np.zeros((NB, LANES, MAX_IN), np.int64); self.B = np.zeros((NB, LANES), np.int64)
        self.out = [SRC_ZERO] * 4; self.n_waves = 1

    # ------------------------------------------------------------------ check
    def check(self):
        assert 1 <= self.n_waves <= MAX_WAVES
        for k in range(NB):
            assert 1 <= self.nsrc[k] <= MAX_SRC and 0 <= self.wave[k] < MAX_WAVES and 0 <= self.shift[k] <= SHIFT_MAX
            for s in self.src[k]:
                assert 0 <= s < NB or SRC_IN0 <= s < SRC_IN0 + IN_GROUPS or s == SRC_ZERO, s
        assert self.W.min() >= -128 and self.W.max() <= 127 and self.B.min() >= -32768 and self.B.max() <= 32767
        for o in self.out: assert 0 <= o < NB or o == SRC_ZERO

    # ------------------------------------------------------------------ run
    def run(self, X, state=None):
        """X: (N, 16) int8 inputs. state: (N, 16, 4) block outputs (None = all zero).
        Returns (Y (N, 16), new state)."""
        X = np.asarray(X, np.int64)
        if X.ndim == 1: X = X[None]
        n = len(X)
        S = np.zeros((n, NB, LANES), np.int64) if state is None else np.array(state, np.int64)
        G = X.reshape(n, IN_GROUPS, LANES)
        zero = np.zeros((n, LANES), np.int64)
        for w in range(self.n_waves):
            new = S.copy()
            for k in range(NB):
                if not self.en[k] or self.wave[k] != w: continue
                parts = []
                for j in range(self.nsrc[k]):
                    s = self.src[k, j]
                    parts.append(S[:, s] if s < NB else G[:, s - SRC_IN0] if s < SRC_IN0 + IN_GROUPS else zero)
                x = np.concatenate(parts, 1)
                acc = x @ self.W[k, :, :x.shape[1]].T + self.B[k]
                assert np.abs(acc).max() < (1 << (ACC_BITS - 1)), f"NB{k}: 24-bit accumulator overflow"
                if self.relu[k]: acc = np.maximum(acc, 0)
                s_ = self.shift[k]
                v = (acc + ((1 << (s_ - 1)) if s_ else 0)) >> s_
                new[:, k] = np.clip(v, 0, 127) if self.relu[k] else np.clip(v, -128, 127)
            S = new                                   # commit at the end of the wave
        Y = np.concatenate([S[:, o] if o < NB else zero for o in self.out], 1)
        return Y, S

    def run_slow(self, x, state=None):
        """plain-Python reference written independently, to cross-check run()"""
        S = [[0] * LANES for _ in range(NB)] if state is None else [list(map(int, r)) for r in state]
        for w in range(self.n_waves):
            new = [r[:] for r in S]
            for k in range(NB):
                if not self.en[k] or self.wave[k] != w: continue
                inp = []
                for j in range(int(self.nsrc[k])):
                    s = int(self.src[k, j])
                    if s < NB: inp += S[s]
                    elif s < SRC_IN0 + IN_GROUPS: inp += [int(v) for v in x[4 * (s - SRC_IN0):4 * (s - SRC_IN0) + 4]]
                    else: inp += [0] * 4
                for l in range(LANES):
                    acc = int(self.B[k, l]) + sum(inp[i] * int(self.W[k, l, i]) for i in range(len(inp)))
                    if self.relu[k] and acc < 0: acc = 0
                    s_ = int(self.shift[k])
                    if s_: acc += 1 << (s_ - 1)
                    v = acc >> s_
                    new[k][l] = min(max(v, 0 if self.relu[k] else -128), 127)
            S = new
        return sum((S[o] if o < NB else [0] * 4 for o in self.out), []), S

    # ------------------------------------------------------------------ image
    def cfg_word(self, k):
        v = int(self.en[k]) | int(self.wave[k]) << 1 | int(self.nsrc[k] - 1) << 4 | int(self.relu[k]) << 7 | int(self.shift[k]) << 8
        for j in range(MAX_SRC): v |= int(self.src[k, j]) << (13 + 5 * j)
        return v

    def glob_word(self):
        v = 0
        for j, o in enumerate(self.out): v |= int(o) << (5 * j)
        return v | (self.n_waves - 1) << 20

    def weight_words(self, k):
        """34 words x 4 lanes (uint8) of block k"""
        m = np.zeros((WORDS, LANES), np.uint8)
        b = self.B[k] & 0xFFFF
        m[0], m[1] = b & 0xFF, b >> 8
        m[2:] = (self.W[k].T & 0xFF)
        return m

    def image(self):
        self.check()
        out = bytearray()
        for k in range(NB): out += self.cfg_word(k).to_bytes(8, "little")
        out += self.glob_word().to_bytes(4, "little")
        for k in range(NB): out += self.weight_words(k).tobytes()
        assert len(out) == IMG_BYTES
        return bytes(out)

    def crc32(self):
        return zlib.crc32(self.image()) & 0xFFFFFFFF

    @staticmethod
    def from_image(img):
        f = Fabric()
        for k in range(NB):
            v = int.from_bytes(img[8 * k:8 * k + 8], "little")
            f.en[k] = v & 1; f.wave[k] = v >> 1 & 7; f.nsrc[k] = (v >> 4 & 7) + 1; f.relu[k] = v >> 7 & 1
            f.shift[k] = v >> 8 & 31
            for j in range(MAX_SRC): f.src[k, j] = v >> (13 + 5 * j) & 31
        g = int.from_bytes(img[128:132], "little")
        f.out = [g >> (5 * j) & 31 for j in range(4)]; f.n_waves = (g >> 20 & 7) + 1
        p = CFG_BYTES
        for k in range(NB):
            m = np.frombuffer(img[p:p + WORDS * LANES], np.uint8).reshape(WORDS, LANES).astype(np.int64); p += WORDS * LANES
            b = m[0] | m[1] << 8; f.B[k] = np.where(b > 32767, b - 65536, b)
            w = m[2:].T; f.W[k] = np.where(w > 127, w - 256, w)
        return f


# ---------------------------------------------------------------------- compiler
def compile_net(net):
    """net = dict(name, inputs=n_in, layers=[dict(name, n, src=[...], W, b, shift, relu)], outputs=[names])
    src entries: "in" (all input groups), a layer name, or "prev:<layer>" (that layer's value from
    the previous inference: recurrence). W: (n, total source width) with source widths as listed
    (input width = n_in, layer width = its n). Returns (Fabric, placement dict)."""
    f = Fabric(); nb_of, wave_of, width = {}, {}, {"in": net["inputs"]}
    n_in_groups = -(-net["inputs"] // LANES)
    assert net["inputs"] <= N_X
    nxt = 0
    for L in net["layers"]:
        assert L["n"] >= 1
        width[L["name"]] = L["n"]
        deps = [s for s in L["src"] if not s.startswith("prev:")]
        w = 1 + max([wave_of[s] for s in deps if s != "in"], default=-1)
        wave_of[L["name"]] = w
        nbs = list(range(nxt, nxt + -(-L["n"] // LANES))); nxt += len(nbs)
        assert nxt <= NB, f"network needs more than {NB} neuron blocks"
        nb_of[L["name"]] = nbs
        # source groups and the column map of W
        groups, cols = [], []                     # cols: for each fabric input slot, W column or -1
        c0 = 0
        for s in L["src"]:
            name = s[5:] if s.startswith("prev:") else s
            if name == "in":
                for g in range(n_in_groups):
                    groups.append(SRC_IN0 + g)
                    cols += [c0 + 4 * g + i if 4 * g + i < net["inputs"] else -1 for i in range(LANES)]
            else:
                if s.startswith("prev:"):
                    pass                          # wave checked after all layers are placed
                for gi, k in enumerate(nb_of[name] if name in nb_of else _later(net, name, nxt, nb_of)):
                    groups.append(k)
                    cols += [c0 + 4 * gi + i if 4 * gi + i < width.get(name, _n(net, name)) else -1 for i in range(LANES)]
            c0 += width.get(name, _n(net, name)) if name != "in" else net["inputs"]
        assert len(groups) <= MAX_SRC, f"layer {L['name']}: {len(groups)} source groups > {MAX_SRC}"
        W = np.asarray(L["W"], np.int64); b = np.asarray(L["b"], np.int64)
        assert W.shape == (L["n"], c0), (L["name"], W.shape, c0)
        for bi, k in enumerate(nbs):
            f.en[k] = 1; f.wave[k] = w; f.nsrc[k] = len(groups); f.relu[k] = int(L["relu"]); f.shift[k] = L["shift"]
            f.src[k, :len(groups)] = groups
            for l in range(LANES):
                j = 4 * bi + l
                if j >= L["n"]: continue
                f.B[k, l] = b[j]
                for slot, c in enumerate(cols):
                    if c >= 0: f.W[k, l, slot] = W[j, c]
    for L in net["layers"]:                       # recurrence: the source must not run before this layer
        for s in L["src"]:
            if s.startswith("prev:"):
                assert wave_of[s[5:]] >= wave_of[L["name"]], f"{L['name']}: prev:{s[5:]} runs in an earlier wave"
    og = [k for o in net["outputs"] for k in nb_of[o]]
    assert len(og) <= 4, "at most 4 output groups (16 outputs)"
    f.out = og + [SRC_ZERO] * (4 - len(og))
    f.n_waves = 1 + max(wave_of.values())
    f.check()
    return f, dict(blocks=nb_of, waves=wave_of)


def _n(net, name):
    return next(L["n"] for L in net["layers"] if L["name"] == name)


def _later(net, name, nxt, nb_of):
    """block ids of a layer that is placed later (only legal for prev: sources)"""
    k = nxt
    for L in net["layers"]:
        if L["name"] in nb_of: continue
        cnt = -(-L["n"] // LANES)
        if L["name"] == name: return list(range(k, k + cnt))
        k += cnt
    raise KeyError(name)


def from_6x4(model):
    """a NetSilcon-6x4 model file (4 -> 6 -> 6 -> 6 -> 6 -> 2) as a fabric network"""
    sizes = [4, 6, 6, 6, 6, 2]
    w, b = list(model["weights"]), list(model["biases"])
    layers, pw, pb, prev = [], 0, 0, "in"
    for l in range(5):
        ni, no = sizes[l], sizes[l + 1]
        W = np.array(w[pw:pw + ni * no]).reshape(no, ni); pw += ni * no
        layers.append(dict(name=f"L{l+1}", n=no, src=[prev], W=W, b=b[pb:pb + no], shift=model["shifts"][l], relu=l < 4))
        pb += no; prev = f"L{l+1}"
    return dict(name=model["name"], inputs=4, layers=layers, outputs=["L5"])


if __name__ == "__main__":
    rng = np.random.default_rng(0)
    f = Fabric()
    for k in range(NB):
        f.en[k] = 1; f.wave[k] = rng.integers(0, 4); f.nsrc[k] = rng.integers(1, 9); f.relu[k] = rng.integers(0, 2)
        f.shift[k] = rng.integers(6, 14); f.src[k] = rng.choice(list(range(20)) + [31], 8)
    f.W = rng.integers(-128, 128, (NB, LANES, MAX_IN)); f.B = rng.integers(-3000, 3000, (NB, LANES))
    f.out = [3, 7, 11, 31]; f.n_waves = 4
    X = rng.integers(-128, 128, (10, N_X)); st = None; st2 = None
    for t in range(3):                         # three steps: also checks the carried state
        Y, st = f.run(X, st)
        for i in range(10):
            ys, s2 = f.run_slow(X[i], None if t == 0 else st_prev[i])
            assert list(Y[i]) == ys, (t, i)
        st_prev = st.copy()
    assert Fabric.from_image(f.image()).image() == f.image()
    print(f"self-check OK: run == run_slow (random wiring incl. recurrence, 3 steps); image {IMG_BYTES} bytes round-trips")
