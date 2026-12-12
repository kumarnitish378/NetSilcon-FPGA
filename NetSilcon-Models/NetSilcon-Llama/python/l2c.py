"""
NetSilcon-Llama: run small pretrained llama2.c models (Karpathy, MIT license) on NetSilcon-RV96.

This file: read the llama2.c model and tokenizer files, and a float32 reference forward pass that
follows run.c step by step (RMSNorm, RoPE, grouped-query attention with a KV cache, SwiGLU feed
forward, tied or separate classifier). The int8 version for the chip is in l2c_int8.py.

llama2.c checkpoint (.bin, legacy version 0 as used by stories260K):
    int32 x 7 : dim, hidden_dim, n_layers, n_heads, n_kv_heads, vocab_size, seq_len
                (vocab_size < 0 means the classifier is NOT shared with the token embedding)
    float32   : token_embedding (vocab, dim), rms_att (L, dim), wq (L, dim, dim),
                wk (L, kv_dim, dim), wv (L, kv_dim, dim), wo (L, dim, dim), rms_ffn (L, dim),
                w1 (L, hidden, dim), w2 (L, dim, hidden), w3 (L, hidden, dim), rms_final (dim),
                2 x (seq_len, head_size / 2) old RoPE tables (skipped), [wcls (vocab, dim)]
    (matrices are stored as (out, in), row-major, the way run.c's matmul reads them)
tokenizer (.bin): int32 max_token_length, then per token: float32 score, int32 len, bytes
"""
import struct
import numpy as np


class Config:
    def __init__(self, dim, hidden_dim, n_layers, n_heads, n_kv_heads, vocab_size, seq_len):
        self.shared = vocab_size > 0
        self.dim, self.hidden_dim, self.n_layers = dim, hidden_dim, n_layers
        self.n_heads, self.n_kv_heads = n_heads, n_kv_heads
        self.vocab_size, self.seq_len = abs(vocab_size), seq_len
        self.head_size = dim // n_heads
        self.kv_dim = dim * n_kv_heads // n_heads
        self.kv_mul = n_heads // n_kv_heads

    def __repr__(self):
        return (f"dim {self.dim}, hidden {self.hidden_dim}, layers {self.n_layers}, heads {self.n_heads}, "
                f"kv heads {self.n_kv_heads}, vocab {self.vocab_size}, seq_len {self.seq_len}, "
                f"{'shared' if self.shared else 'separate'} classifier")


def load_model(path):
    raw = open(path, "rb").read()
    hdr = struct.unpack("<7i", raw[:28])
    c = Config(*hdr)
    f = np.frombuffer(raw[28:], dtype="<f4")
    p, W = 0, {}

    def take(name, *shape):
        nonlocal p
        n = int(np.prod(shape))
        W[name] = f[p:p + n].reshape(shape).astype(np.float32)
        p += n
    L, d, h, kv, hs = c.n_layers, c.dim, c.hidden_dim, c.kv_dim, c.head_size
    take("tok", c.vocab_size, d); take("rms_att", L, d)
    take("wq", L, d, d); take("wk", L, kv, d); take("wv", L, kv, d); take("wo", L, d, d)
    take("rms_ffn", L, d); take("w1", L, h, d); take("w2", L, d, h); take("w3", L, h, d)
    take("rms_final", d)
    p += c.seq_len * hs // 2 * 2                      # old RoPE tables, not used
    W["cls"] = W["tok"] if c.shared else f[p:p + c.vocab_size * d].reshape(c.vocab_size, d).astype(np.float32)
    if not c.shared:
        p += c.vocab_size * d
    assert p == len(f), f"file has {len(f) - p} unread floats"
    return c, W


def n_params(c, W):
    n = sum(v.size for k, v in W.items() if k != "cls")
    return n + (0 if c.shared else W["cls"].size)


def save_model(path, c, W):
    """write a llama2.c legacy .bin (used for the random test model)"""
    out = bytearray(struct.pack("<7i", c.dim, c.hidden_dim, c.n_layers, c.n_heads, c.n_kv_heads,
                                c.vocab_size if c.shared else -c.vocab_size, c.seq_len))
    for k in ("tok", "rms_att", "wq", "wk", "wv", "wo", "rms_ffn", "w1", "w2", "w3", "rms_final"):
        out += W[k].astype("<f4").tobytes()
    out += np.zeros(c.seq_len * c.head_size // 2 * 2, dtype="<f4").tobytes()
    if not c.shared:
        out += W["cls"].astype("<f4").tobytes()
    open(path, "wb").write(out)


class Tokenizer:
    def __init__(self, path, vocab_size):
        raw = open(path, "rb").read()
        self.max_len = struct.unpack("<i", raw[:4])[0]
        p, self.vocab, self.scores = 4, [], []
        for _ in range(vocab_size):
            s, n = struct.unpack("<fi", raw[p:p + 8]); p += 8
            self.vocab.append(raw[p:p + n]); self.scores.append(s); p += n
        self.index = {t: i for i, t in enumerate(self.vocab)}

    def decode(self, prev, tok):
        """as run.c: drop the leading space after BOS (1), turn <0xXX> into the byte"""
        piece = self.vocab[tok]
        if prev == 1 and piece.startswith(b" "):
            piece = piece[1:]
        if piece.startswith(b"<0x") and piece.endswith(b">") and len(piece) == 6:
            piece = bytes([int(piece[3:5], 16)])
        return piece

    def encode(self, text, bos=True):
        """run.c's BPE: start from bytes / single characters, merge the best-scoring pair"""
        toks = []
        if text:
            dummy = self.index.get(b" ")
            if dummy is not None:
                toks.append(dummy)
        for ch in text.encode("utf-8"):
            b = bytes([ch])
            toks.append(self.index[b] if b in self.index else self.index.get(b"<0x%02X>" % ch, 0) + 0)
        while True:
            best, bi, bid = -1e10, -1, -1
            for i in range(len(toks) - 1):
                m = self.vocab[toks[i]] + self.vocab[toks[i + 1]]
                j = self.index.get(m)
                if j is not None and self.scores[j] > best:
                    best, bi, bid = self.scores[j], i, j
            if bi < 0:
                break
            toks[bi:bi + 2] = [bid]
        return ([1] if bos else []) + toks


# ---------------------------------------------------------------------- float32 reference (run.c)
def rmsnorm(x, g):
    return g * (x / np.sqrt(np.mean(x * x) + 1e-5))


def rope(v, pos, head_size):
    """rotate pairs (v[i], v[i+1]) by pos * 10000^(-i/head_size), i even, within each head"""
    v = v.copy()
    for i in range(0, len(v), 2):
        hd = i % head_size
        th = pos * 10000.0 ** (-hd / head_size)
        c_, s_ = np.cos(th), np.sin(th)
        a, b = v[i], v[i + 1]
        v[i], v[i + 1] = a * c_ - b * s_, a * s_ + b * c_
    return v


class FloatModel:
    def __init__(self, c, W):
        self.c, self.W = c, W
        self.reset()

    def reset(self):
        c = self.c
        self.kc = np.zeros((c.n_layers, c.seq_len, c.kv_dim), dtype=np.float32)
        self.vc = np.zeros((c.n_layers, c.seq_len, c.kv_dim), dtype=np.float32)

    def forward(self, tok, pos):
        c, W = self.c, self.W
        x = W["tok"][tok].copy()
        hs = c.head_size
        for l in range(c.n_layers):
            xb = rmsnorm(x, W["rms_att"][l])
            q = W["wq"][l] @ xb; k = W["wk"][l] @ xb; v = W["wv"][l] @ xb
            q = rope(q, pos, hs); k = rope(k, pos, hs)
            self.kc[l, pos] = k; self.vc[l, pos] = v
            out = np.zeros(c.dim, dtype=np.float32)
            for h in range(c.n_heads):
                kh = h // c.kv_mul
                qh = q[h * hs:(h + 1) * hs]
                K = self.kc[l, :pos + 1, kh * hs:(kh + 1) * hs]
                a = K @ qh / np.sqrt(hs)
                a = np.exp(a - a.max()); a /= a.sum()
                out[h * hs:(h + 1) * hs] = a @ self.vc[l, :pos + 1, kh * hs:(kh + 1) * hs]
            x = x + W["wo"][l] @ out
            xb = rmsnorm(x, W["rms_ffn"][l])
            h1 = W["w1"][l] @ xb; h3 = W["w3"][l] @ xb
            x = x + W["w2"][l] @ (h1 / (1 + np.exp(-h1)) * h3)
        x = rmsnorm(x, W["rms_final"])
        return W["cls"] @ x


def generate(model, tokens, steps, tok=None):
    """greedy (temperature 0), as `run -t 0`. tokens: prompt ids starting with BOS (1).
    Stops at BOS (1) like run.c. Returns all ids and the text."""
    model.reset()
    out, text = list(tokens), b""
    nxt = None
    for pos in range(min(steps, model.c.seq_len)):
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


def random_model(seed=0, dim=64, hidden=172, layers=5, heads=8, kv_heads=4, vocab=512, seq=512):
    rng = np.random.default_rng(seed)
    c = Config(dim, hidden, layers, heads, kv_heads, vocab, seq)
    s = lambda *sh: (rng.normal(0, 0.1, sh)).astype(np.float32)
    W = dict(tok=s(vocab, dim), rms_att=1 + s(layers, dim), wq=s(layers, dim, dim), wk=s(layers, c.kv_dim, dim),
             wv=s(layers, c.kv_dim, dim), wo=s(layers, dim, dim), rms_ffn=1 + s(layers, dim),
             w1=s(layers, hidden, dim), w2=s(layers, dim, hidden), w3=s(layers, hidden, dim), rms_final=1 + s(dim))
    W["cls"] = W["tok"]
    return c, W


if __name__ == "__main__":
    import sys, tempfile, os
    if len(sys.argv) > 2:                      # python l2c.py stories260K.bin tok512.bin
        c, W = load_model(sys.argv[1]); t = Tokenizer(sys.argv[2], c.vocab_size)
        print(c, f"| {n_params(c, W):,} parameters")
        ids, txt = generate(FloatModel(c, W), t.encode("Once upon a time"), 200, t)
        print(txt)
    else:                                      # self-test: random model, file round trip
        c, W = random_model()
        path = os.path.join(tempfile.mkdtemp(), "r.bin"); save_model(path, c, W)
        c2, W2 = load_model(path)
        assert all(np.array_equal(W[k], W2[k]) for k in W)
        m = FloatModel(c2, W2)
        ids, _ = generate(m, [1, 5, 9], 20)
        print(c2, f"| {n_params(c2, W2):,} parameters | file round trip OK | greedy ids {ids[:12]}")
