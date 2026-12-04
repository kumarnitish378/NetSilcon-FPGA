"""NetSilcon-6x4-8IO core: the network shape, the bit-exact integer model, training and quantization.

Shape: 8 inputs -> 6 -> 6 -> 6 -> 6 -> 8 outputs (ReLU in the 4 hidden layers).
Same maths as NetSilcon-6x4 and bit-exact with fpga/rtl/nn_layer.v:
    acc = bias16 + sum( x_i[int8] * w_i[int8] )        20-bit signed accumulator
    hidden layer: acc = max(acc, 0)                     ReLU (sign bit)
    y   = (acc + 2^(s-1)) >> s                          round + arithmetic shift, s = 0..15 per layer
    y   = clamp 0..127 (hidden) or -128..127 (output)
Decision made by the chip: class = index of the largest output (first one wins a tie).
"""
import numpy as np

SIZES = [8, 6, 6, 6, 6, 8]
L = len(SIZES) - 1
N_W = sum(SIZES[i] * SIZES[i + 1] for i in range(L))      # 204 weights
N_B = sum(SIZES[1:])                                        # 32 biases
N_IMG = N_W + 2 * N_B + L                                   # 273-byte model image
ACC_BITS = 20
ACC_MAX = (1 << (ACC_BITS - 1)) - 1


# --------------------------------------------------------------------------- image + CRC (same as board/ns_loader.v)
def crc16(data, crc=0xFFFF):
    """CRC-16/CCITT-FALSE (poly 0x1021, init 0xFFFF)."""
    for b in data:
        crc ^= b << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc


def image(w, b, sh):
    """The 273 bytes the chip receives: 204 weights, 32 biases (low byte first), 5 shifts."""
    assert len(w) == N_W and len(b) == N_B and len(sh) == L
    out = bytes(v & 0xFF for v in w)
    for v in b:
        out += bytes([v & 0xFF, (v >> 8) & 0xFF])
    return out + bytes(sh)


def split(w_all, b_all):
    Wq, bq, wi, bi = [], [], 0, 0
    for l in range(L):
        n_in, n_out = SIZES[l], SIZES[l + 1]
        Wq.append(np.array(w_all[wi:wi + n_in * n_out], dtype=np.int64).reshape(n_out, n_in))
        bq.append(np.array(b_all[bi:bi + n_out], dtype=np.int64))
        wi += n_in * n_out
        bi += n_out
    return Wq, bq


# --------------------------------------------------------------------------- bit-exact integer model
def int_forward(Wq, bq, shifts, xq, trace=False):
    """xq: (n, 8) ints 0..127 -> (n, 8) ints -128..127."""
    a = np.asarray(xq, dtype=np.int64)
    peaks = []
    for l in range(L):
        acc = a @ np.asarray(Wq[l], dtype=np.int64).T + np.asarray(bq[l], dtype=np.int64)
        peaks.append(int(np.abs(acc).max()))
        assert np.abs(acc).max() <= ACC_MAX, f"layer {l + 1} overflows the {ACC_BITS}-bit accumulator"
        hidden = l < L - 1
        if hidden:
            acc = np.maximum(acc, 0)
        s = int(shifts[l])
        y = (acc + ((1 << (s - 1)) if s else 0)) >> s          # numpy >> on int64 = Verilog >>>
        a = np.clip(y, 0, 127) if hidden else np.clip(y, -128, 127)
    return (a, peaks) if trace else a


def chip_class(y):
    """What the chip reports: index of the largest output, first one wins a tie (same as np.argmax)."""
    return np.argmax(y, axis=-1)


def to_q(X, ranges):
    """Real-world values -> the 0..127 integers the chip receives."""
    return np.clip(np.round(np.asarray(X) / np.asarray(ranges) * 127), 0, 127).astype(np.int64)


# --------------------------------------------------------------------------- float training (numpy, Adam)
def forward(Ws, bs, x):
    acts, pre, a = [x], [], x
    for l in range(L):
        z = a @ Ws[l].T + bs[l]
        pre.append(z)
        a = z if l == L - 1 else np.maximum(z, 0)
        acts.append(a)
    return acts, pre


def train(X, Y, kind, epochs=400, lr=3e-3, batch=128, seed=42, log=print):
    """kind 'classifier': Y = class index, softmax cross-entropy.
       kind 'multilabel': Y = (n, 8) 0/1, one sigmoid per output (ON when the output > 0)."""
    rng = np.random.default_rng(seed)
    Ws = [rng.normal(0, np.sqrt(2.0 / SIZES[i]), (SIZES[i + 1], SIZES[i])) for i in range(L)]
    bs = [np.full(SIZES[i + 1], 0.05) for i in range(L)]
    params = Ws + bs
    m = [np.zeros_like(p) for p in params]
    v = [np.zeros_like(p) for p in params]
    t = 0
    for ep in range(epochs):
        idx = rng.permutation(len(X))
        for s0 in range(0, len(X), batch):
            bi = idx[s0:s0 + batch]
            acts, pre = forward(Ws, bs, X[bi])
            z = acts[-1]
            if kind == "classifier":
                p = np.exp(z - z.max(1, keepdims=True)); p /= p.sum(1, keepdims=True)
                g = p; g[np.arange(len(bi)), Y[bi]] -= 1
            else:
                g = 1 / (1 + np.exp(-z)) - Y[bi]
            g = g / len(bi)
            gW, gb = [None] * L, [None] * L
            for l in reversed(range(L)):
                gW[l] = g.T @ acts[l]
                gb[l] = g.sum(0)
                if l > 0:
                    g = (g @ Ws[l]) * (pre[l - 1] > 0)
            t += 1
            lr_t = lr * (0.1 if ep > epochs * 0.8 else 1.0)
            for i, (pp, gg) in enumerate(zip(params, gW + gb)):
                m[i] = 0.9 * m[i] + 0.1 * gg
                v[i] = 0.999 * v[i] + 0.001 * gg * gg
                pp -= lr_t * (m[i] / (1 - 0.9 ** t)) / (np.sqrt(v[i] / (1 - 0.999 ** t)) + 1e-8)
        if ep % 100 == 0 or ep == epochs - 1:
            log(f"  epoch {ep:4d}  train score {score(forward(Ws, bs, X)[0][-1], Y, kind) * 100:5.1f}%")
    return Ws, bs


def score(out, Y, kind):
    """classifier: accuracy of argmax.  multilabel: per-output accuracy (output > 0 means ON)."""
    if kind == "classifier":
        return float((np.argmax(out, 1) == Y).mean())
    return float(((out > 0).astype(int) == Y).mean())


# --------------------------------------------------------------------------- quantization (same method as NetSilcon-6x4)
def quantize(Ws, bs, xcal):
    """int8 weights (max |w| -> 127 per layer), int16 biases, one power-of-two shift per layer.
    Hidden layers: 99.5th percentile of the activations -> 127. Output layer: 90th percentile of
    |score| -> 127 (very confident scores saturate, which never changes the decision)."""
    s_in = 1.0 / 127.0
    Wq, bq, shifts = [], [], []
    a = np.asarray(xcal, dtype=np.int64)
    for l in range(L):
        s_w = np.abs(Ws[l]).max() / 127.0
        W = np.clip(np.round(Ws[l] / s_w), -127, 127).astype(np.int64)
        b = np.round(bs[l] / (s_in * s_w)).astype(np.int64)
        assert np.abs(b).max() <= 32767, f"layer {l + 1} bias does not fit int16"
        acc = a @ W.T + b
        hidden = l < L - 1
        peak = np.percentile(np.maximum(acc, 0), 99.5) if hidden else np.percentile(np.abs(acc), 90)
        s = max(0, int(np.ceil(np.log2(max(peak, 1) / 127.0))))
        assert s <= 15, "shift does not fit 4 bits"
        Wq.append(W); bq.append(b); shifts.append(s)
        y = ((np.maximum(acc, 0) if hidden else acc) + ((1 << (s - 1)) if s else 0)) >> s
        a = np.clip(y, 0, 127) if hidden else np.clip(y, -128, 127)
        s_in = s_in * s_w * (2 ** s)
    return Wq, bq, shifts


if __name__ == "__main__":
    # self-check: sizes, image length, CRC of the standard test string, a hand-computed neuron
    assert (N_W, N_B, N_IMG) == (204, 32, 273)
    assert crc16(b"123456789") == 0x29B1
    full = image([1] * N_W, [-2] * N_B, [3] * L)
    c = crc16(full)
    assert crc16(full + bytes([c >> 8, c & 0xFF])) == 0, "image + its CRC must leave remainder 0"
    Wq = [np.zeros((SIZES[i + 1], SIZES[i]), int) for i in range(L)]
    bq = [np.zeros(SIZES[i + 1], int) for i in range(L)]
    Wq[0][0, :] = 1; bq[0][0] = 3; Wq[4][7, 0] = -1        # path: sum of inputs -> neuron 0 -> -out7
    for l in (1, 2, 3): Wq[l][0, 0] = 1
    y = int_forward(Wq, bq, [2, 0, 0, 0, 0], [[10] * 8])
    # layer 1: (80 + 3 + 2) >> 2 = 21 ; passes through ; output 7 = -21
    assert y[0, 7] == -21 and y[0, 0] == 0 and chip_class(y)[0] == 0
    print("nn8 self-check: PASS (204 weights, 32 biases, 273-byte image, CRC, integer maths)")
