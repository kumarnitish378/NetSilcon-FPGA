"""
Operator network (OpNet): a network that learns an EQUATION instead of a weight matrix.

Same idea as the logic gate networks (NetSilcon-6x4-LGNs), one level up: there every node
learns WHICH GATE it is (AND, OR, XOR...); here every node learns WHICH MATHS OPERATION it is,
and which two signals feed it.

    node = op( s1 * a + c1 , s2 * b + c2 )        op in {add, mul, min, max}
                                                   a, b = any input or any earlier node
                                                   s1, c1, s2, c2 = four learned constants

Training (all numpy, hand-written gradients):
  1. soft:  every choice (op, source a, source b, output source) is a softmax mix; the softmax
            temperature falls from 1 to tau_end, so the mixes become nearly one-hot
  2. hard:  the forward pass uses only the strongest choice (one-hot); gradients still flow through
            the softmax ("straight-through"), so the network learns to work with its own hard form
  3. fixed: the structure is frozen, only the constants are tuned
After training, nodes that no output depends on are dropped. What remains is a short program:
one line per node, readable by a person, and a fixed datapath in hardware (no weight memory).

Integer model (bit-exact with the generated Verilog):
  node values are fixed point with F fractional bits, clamped to +-CLAMP; scale constants have
  G fractional bits; inputs are the raw 0..127 sensor codes (the 1/127 is folded into the scale).
"""
import json
import math

import numpy as np

OPS = ("add", "mul", "min", "max")
CLAMP = 4.0          # node values are limited to -4..+4 (also in hardware)
F = 10               # fractional bits of node values      (value * 1024)
G = 14               # fractional bits of scale constants  (s * 16384)
INIT_STD = 0.1       # spread of the initial choice logits (larger: each node starts with a few clear sources)


def csd(v, k):
    """nearest integer to v made of at most k signed powers of two (shift-and-add constant)"""
    v = int(round(v)); out = 0; r = v
    for _ in range(k):
        if r == 0:
            break
        a = abs(r); lo = 1 << (a.bit_length() - 1); hi = lo << 1
        p = lo if a - lo <= hi - a else hi
        out += p if r > 0 else -p
        r = v - out
    return out


def _softmax(z, axis):
    z = z - z.max(axis=axis, keepdims=True)
    e = np.exp(z)
    return e / e.sum(axis=axis, keepdims=True)


def _onehot_like(p, axis):
    h = np.zeros_like(p)
    idx = p.argmax(axis=axis)
    np.put_along_axis(h, np.expand_dims(idx, axis), 1.0, axis=axis)
    return h


def _softmax_back(p, gM, tau, axis):
    """gradient wrt logits of M = softmax(logits / tau), given dL/dM (straight-through uses the same)."""
    return p * (gM - (p * gM).sum(axis=axis, keepdims=True)) / tau


class OpNet:
    def __init__(self, n_in, layers, n_out, rng, in_names=None, out_names=None, wiring="learned", head="select", l1=0.0):
        self.n_in, self.layers, self.n_out = n_in, list(layers), n_out
        self.in_names = in_names or [f"x{i}" for i in range(n_in)]
        self.out_names = out_names or [f"y{i}" for i in range(n_out)]
        self.P = []                       # pool size seen by each layer
        p = n_in + 1                      # inputs + the constant 1
        self.L = []
        for N in self.layers:
            self.P.append(p)
            sgn = lambda: rng.choice([-1.0, 1.0], N) * rng.uniform(0.5, 1.5, N)
            self.L.append(dict(
                alpha=rng.normal(0, INIT_STD, (p, N)), beta=rng.normal(0, INIT_STD, (p, N)),
                gamma=rng.normal(0, INIT_STD, (N, len(OPS))),
                s1=sgn(), c1=rng.normal(0, 0.3, N), s2=sgn(), c2=rng.normal(0, 0.3, N)))
            p += N
        self.p_total = p
        self.head_kind, self.l1 = head, l1
        if head == "select":          # each output = s * (one chosen node) + c
            self.head = dict(sel=rng.normal(0, 0.1, (p, n_out)), hs=np.ones(n_out), hc=np.zeros(n_out))
        else:                         # "sum": each output = c + sum of w_k * node_k (sparse after pruning)
            self.head = dict(Wh=rng.normal(0, 0.01, (p, n_out)), bh=np.zeros(n_out))
            self.mask = np.ones((p, n_out))
        self.frozen = False               # True: structure fixed, only constants train
        self.wiring = wiring
        if wiring == "random":            # like the logic gate networks: fixed random wiring, learn the op
            for l, d in enumerate(self.L):
                p = self.P[l]
                for key in ("alpha", "beta"):
                    d[key] = np.zeros((p, self.layers[l]))
                ia = rng.integers(0, p, self.layers[l])
                ib = (ia + rng.integers(1, p, self.layers[l])) % p
                d["alpha"][ia, np.arange(self.layers[l])] = 50.0
                d["beta"][ib, np.arange(self.layers[l])] = 50.0

    # ------------------------------------------------------------------ parameters
    def params(self):
        out = []
        for l, d in enumerate(self.L):
            keys = ("s1", "c1", "s2", "c2") if self.frozen else (
                ("gamma",) if self.wiring == "random" else ("alpha", "beta", "gamma")) + ("s1", "c1", "s2", "c2")
            out += [(f"L{l}.{k}", d, k) for k in keys]
        if self.head_kind == "select":
            keys = ("hs", "hc") if self.frozen else ("sel", "hs", "hc")
        else:
            keys = ("Wh", "bh")
        out += [(f"H.{k}", self.head, k) for k in keys]
        return out

    # ------------------------------------------------------------------ float forward / backward
    def forward(self, X, tau=1.0, hard=False, rng=None):
        """rng given: Gumbel noise on every choice (training only), so the network learns to live
        with sampled one-hot choices instead of smooth mixes."""
        B = len(X)
        gn = (lambda shape: -np.log(-np.log(rng.uniform(1e-9, 1, shape)))) if rng is not None else (lambda shape: 0.0)
        Pm = np.concatenate([X, np.ones((B, 1))], 1)
        cache = []
        for l, d in enumerate(self.L):
            pa = _softmax((d["alpha"] + gn(d["alpha"].shape)) / tau, 0)
            pb = _softmax((d["beta"] + gn(d["beta"].shape)) / tau, 0)
            pg = _softmax((d["gamma"] + gn(d["gamma"].shape)) / tau, 1)
            SA, SB, W = (_onehot_like(pa, 0), _onehot_like(pb, 0), _onehot_like(pg, 1)) if hard else (pa, pb, pg)
            A, Bv = Pm @ SA, Pm @ SB
            s1, c1, s2, c2 = self._qc(d["s1"], SA), self._qq(d["c1"]), self._qc(d["s2"], SB), self._qq(d["c2"])
            d["_s1"], d["_s2"] = s1, s2
            u, v = s1 * A + c1, s2 * Bv + c2
            ops = np.stack([u + v, u * v, np.minimum(u, v), np.maximum(u, v)], 2)    # (B, N, K)
            O_raw = (ops * W[None]).sum(2)
            O = np.clip(O_raw, -CLAMP, CLAMP)
            cache.append((Pm, pa, pb, pg, SA, SB, W, A, Bv, u, v, ops, O_raw))
            Pm = np.concatenate([Pm, O], 1)
        if self.head_kind == "sum":
            self._cache = (cache, Pm, None, None, None, tau)
            Wq = self._qhead()
            return Pm @ (Wq * self.mask) + self._qq(self.head["bh"])
        ph = _softmax((self.head["sel"] + gn(self.head["sel"].shape)) / tau, 0)
        H = _onehot_like(ph, 0) if hard else ph
        Z = Pm @ H
        Y = self.head["hs"] * Z + self.head["hc"]
        self._cache = (cache, Pm, ph, H, Z, tau)
        return Y

    def backward(self, gY):
        cache, Pm, ph, H, Z, tau = self._cache
        g = {}
        if self.head_kind == "sum":
            Wm = self._qhead() * self.mask
            g["H.Wh"] = (Pm.T @ gY + self.l1 * np.sign(Wm)) * self.mask
            g["H.bh"] = gY.sum(0)
            gPm = gY @ Wm.T
        else:
            gZ = gY * self.head["hs"]
            g["H.hs"] = (gY * Z).sum(0)
            g["H.hc"] = gY.sum(0)
            g["H.sel"] = _softmax_back(ph, Pm.T @ gZ, tau, 0)
            gPm = gZ @ H.T
        for l in range(len(self.L) - 1, -1, -1):
            d = self.L[l]
            Pl, pa, pb, pg, SA, SB, W, A, Bv, u, v, ops, O_raw = cache[l]
            p0 = self.P[l]
            gO = gPm[:, p0:] * (np.abs(O_raw) < CLAMP)
            gPm = gPm[:, :p0].copy()
            g[f"L{l}.gamma"] = _softmax_back(pg, (gO[:, :, None] * ops).sum(0), tau, 1)
            le = u <= v
            gu = gO * (W[:, 0] + W[:, 1] * v + W[:, 2] * le + W[:, 3] * ~le)
            gv = gO * (W[:, 0] + W[:, 1] * u + W[:, 2] * ~le + W[:, 3] * le)
            g[f"L{l}.s1"], g[f"L{l}.c1"] = (gu * A).sum(0), gu.sum(0)
            g[f"L{l}.s2"], g[f"L{l}.c2"] = (gv * Bv).sum(0), gv.sum(0)
            ga, gb = gu * d["_s1"], gv * d["_s2"]
            g[f"L{l}.alpha"] = _softmax_back(pa, Pl.T @ ga, tau, 0)
            g[f"L{l}.beta"] = _softmax_back(pb, Pl.T @ gb, tau, 0)
            gPm += ga @ SA.T + gb @ SB.T
        return g

    # ------------------------------------------------------------------ training
    def fit(self, X, Y, epochs, lr, tau0, tau1, hard, rng, wout=None, batch=256, log=print, tag="", gumbel=False):
        wout = np.ones(self.n_out) if wout is None else np.asarray(wout)
        st = {name: (np.zeros_like(d[k]), np.zeros_like(d[k])) for name, d, k in self.params()}
        t = 0
        n = len(X)
        for ep in range(epochs):
            tau = tau0 * (tau1 / tau0) ** (ep / max(1, epochs - 1))
            lr_ep = lr * 0.5 * (1 + math.cos(math.pi * ep / epochs))
            perm = rng.permutation(n)
            tot = 0.0
            for i in range(0, n, batch):
                idx = perm[i:i + batch]
                out = self.forward(X[idx], tau, hard, rng if gumbel and not self.frozen else None)
                err = out - Y[idx]
                tot += float((err * err * wout).sum())
                gr = self.backward(2 * err * wout / len(idx))
                t += 1
                for name, d, k in self.params():
                    gk = gr[name]
                    m, v = st[name]
                    m *= 0.9
                    m += 0.1 * gk
                    v *= 0.999
                    v += 0.001 * gk * gk
                    d[k] -= lr_ep * (m / (1 - 0.9 ** t)) / (np.sqrt(v / (1 - 0.999 ** t)) + 1e-8)
            if ep % 10 == 0 or ep == epochs - 1:
                log(f"  {tag} epoch {ep:3d}  tau {tau:.3f}  loss {tot / n:.5f}")

    # ------------------------------------------------------------------ short constants (straight-through)
    csd_k = 0          # 0: full 14-bit constants; k: every scale is at most k signed powers of two

    def _scale_of(self, src):
        return 2 ** (F + G) / 127 if src < self.n_in else 2 ** G

    def _qc(self, svec, S):
        if not self.csd_k:
            return svec
        src = S.argmax(0)
        return np.array([s if k == self.n_in else csd(s * self._scale_of(k), self.csd_k) / self._scale_of(k)
                         for s, k in zip(svec, src)])

    def _qq(self, c):
        return np.round(c * 2 ** F) / 2 ** F if self.csd_k else c

    def _qhead(self):
        W = self.head["Wh"]
        if not self.csd_k:
            return W
        Q = np.zeros_like(W)
        for i, o in zip(*np.nonzero(self.mask)):
            if i == self.n_in:
                continue
            Q[i, o] = csd(W[i, o] * self._scale_of(i), self.csd_k) / self._scale_of(i)
        return Q

    def finalize_constants(self):
        """write the quantized constants back, so structure() exports exactly what was trained"""
        if not self.csd_k:
            return
        for l, d in enumerate(self.L):
            pa = _onehot_like(_softmax(d["alpha"] / 0.05, 0), 0); pb = _onehot_like(_softmax(d["beta"] / 0.05, 0), 0)
            d["s1"], d["s2"] = self._qc(d["s1"], pa), self._qc(d["s2"], pb)
            d["c1"], d["c2"] = self._qq(d["c1"]), self._qq(d["c2"])
        self.head["Wh"] = self._qhead() * self.mask
        self.head["bh"] = self._qq(self.head["bh"])

    @staticmethod
    def from_equation(eq, layers, rng):
        """rebuild a frozen, hard OpNet from a trained Equation (to tune its constants again)"""
        n_in, n_out = eq.n_in, len(eq.outs)
        net = OpNet(n_in, layers, n_out, rng, eq.st["in_names"], eq.st["out_names"], head="sum")
        for d in net.L:
            d["alpha"][:] = -50; d["beta"][:] = -50; d["gamma"][:] = -50
            d["s1"][:] = 0; d["s2"][:] = 0; d["c1"][:] = 0; d["c2"][:] = 0
            d["alpha"][0, :] = 50; d["beta"][0, :] = 50; d["gamma"][:, 0] = 50
        starts = np.cumsum([0] + layers)
        for nd in eq.nodes:
            g = nd["id"] - (n_in + 1)
            l = int(np.searchsorted(starts, g, side="right") - 1); j = g - starts[l]
            d = net.L[l]
            d["alpha"][:, j] = -50; d["alpha"][nd["a"], j] = 50
            d["beta"][:, j] = -50; d["beta"][nd["b"], j] = 50
            d["gamma"][j, :] = -50; d["gamma"][j, OPS.index(nd["op"])] = 50
            d["s1"][j], d["c1"][j], d["s2"][j], d["c2"][j] = nd["s1"], nd["c1"], nd["s2"], nd["c2"]
        net.head["Wh"][:] = 0; net.mask[:] = 0
        for o, out in enumerate(eq.outs):
            for t in out["terms"]:
                net.head["Wh"][t["src"], o] = t["s"]; net.mask[t["src"], o] = 1
            net.head["bh"][o] = out["c"]
        net.frozen = True
        return net

    # ------------------------------------------------------------------ pruning (sum head)
    def prune(self, X, Y, k_terms, wout=None):
        """Keep the k_terms largest contributions per output (|w| x spread of the node in the hard
        network), then refit those weights and the offset by least squares."""
        self.forward(X, 0.05, True)
        Pm = self._cache[1]
        std = Pm.std(0)
        self.mask[:] = 0
        Wm = self.head["Wh"]
        for o in range(self.n_out):
            contrib = np.abs(Wm[:, o]) * std
            contrib[self.n_in] = 0                       # the constant column is the offset bh
            keep = np.argsort(-contrib)[:k_terms]
            keep = keep[contrib[keep] > 0]
            self.mask[keep, o] = 1
            A = np.c_[Pm[:, keep], np.ones(len(Pm))]
            th = np.linalg.lstsq(A, Y[:, o], rcond=None)[0]
            Wm[:, o] = 0
            Wm[keep, o] = th[:-1]
            self.head["bh"][o] = th[-1]

    # ------------------------------------------------------------------ hard structure
    def structure(self):
        """The hardened network: for every node its op, sources and constants; only live nodes."""
        names = list(self.in_names) + ["1"]
        nodes = []
        for l, d in enumerate(self.L):
            for j in range(self.layers[l]):
                nodes.append(dict(id=len(names), op=OPS[int(d["gamma"][j].argmax())],
                                  a=int(d["alpha"][:, j].argmax()), b=int(d["beta"][:, j].argmax()),
                                  s1=float(d["s1"][j]), c1=float(d["c1"][j]),
                                  s2=float(d["s2"][j]), c2=float(d["c2"][j])))
                names.append(f"n{len(names)}")
        if self.head_kind == "sum":
            Wm = self.head["Wh"] * self.mask
            outs = [dict(terms=[dict(src=int(i), s=float(Wm[i, o])) for i in np.nonzero(Wm[:, o])[0]],
                         c=float(self.head["bh"][o])) for o in range(self.n_out)]
        else:
            outs = [dict(terms=[dict(src=int(self.head["sel"][:, o].argmax()), s=float(self.head["hs"][o]))],
                         c=float(self.head["hc"][o])) for o in range(self.n_out)]
        live = set()
        stack = [t["src"] for o in outs for t in o["terms"]]
        first = self.n_in + 1
        while stack:
            k = stack.pop()
            if k < first or k in live:
                continue
            live.add(k)
            nd = nodes[k - first]
            stack += [nd["a"], nd["b"]]
        nodes = [n for n in nodes if n["id"] in live]
        return dict(n_in=self.n_in, in_names=list(self.in_names), out_names=list(self.out_names),
                    nodes=nodes, outputs=outs)


# ====================================================================== the trained equation
class Equation:
    """A hardened OpNet: float evaluation, integer (hardware) evaluation, printing."""

    def __init__(self, st):
        self.st = st
        self.n_in = st["n_in"]
        self.nodes = st["nodes"]
        self.outs = [o if "terms" in o else dict(terms=[dict(src=o["src"], s=o["s"])], c=o["c"]) for o in st["outputs"]]
        self._int_consts()

    # ---------------- names / printing
    def name(self, k):
        if k < self.n_in:
            return self.st["in_names"][k]
        if k == self.n_in:
            return "1"
        return f"n{k}"

    @staticmethod
    def _term(s, c, src):
        if src == "1":
            return f"{s + c:+.3f}"
        t = f"{s:.3f}*{src}" if abs(s - 1) > 5e-4 else src
        if abs(s + 1) <= 5e-4:
            t = f"-{src}"
        return t + (f" {'+' if c >= 0 else '-'} {abs(c):.3f}" if abs(c) >= 5e-4 else "")

    def program(self):
        lines = []
        for nd in self.nodes:
            u = self._term(nd["s1"], nd["c1"], self.name(nd["a"]))
            v = self._term(nd["s2"], nd["c2"], self.name(nd["b"]))
            if nd["op"] == "add":
                e = f"({u}) + ({v})"
            elif nd["op"] == "mul":
                e = f"({u}) * ({v})"
            else:
                e = f"{nd['op']}({u}, {v})"
            lines.append(f"{self.name(nd['id'])} = {e}")
        for o, name in zip(self.outs, self.st["out_names"]):
            parts = []
            for t in o["terms"]:
                if t["src"] == self.n_in:
                    parts.append(f"{t['s']:+.3f}")
                else:
                    parts.append(f"{'+' if t['s'] >= 0 else '-'} {abs(t['s']):.3f}*{self.name(t['src'])}")
            body = " ".join(parts).lstrip("+ ")
            body = (body + f" {'+' if o['c'] >= 0 else '-'} {abs(o['c']):.3f}") if body else f"{o['c']:.3f}"
            lines.append(f"{name} = clip({body}, -1, 1)")
        return "\n".join(lines)

    def op_counts(self):
        c = {op: 0 for op in OPS}
        for nd in self.nodes:
            c[nd["op"]] += 1
        return c

    # ---------------- float evaluation (inputs as values 0..1, i.e. q / 127)
    def forward_float(self, X):
        vals = {k: X[:, k] for k in range(self.n_in)}
        vals[self.n_in] = np.ones(len(X))
        for nd in self.nodes:
            u = nd["s1"] * vals[nd["a"]] + nd["c1"]
            v = nd["s2"] * vals[nd["b"]] + nd["c2"]
            r = {"add": u + v, "mul": u * v, "min": np.minimum(u, v), "max": np.maximum(u, v)}[nd["op"]]
            vals[nd["id"]] = np.clip(r, -CLAMP, CLAMP)
        return np.stack([np.clip(sum(t["s"] * vals[t["src"]] for t in o["terms"]) + o["c"], -1, 1) for o in self.outs], 1)

    # ---------------- integer evaluation (bit-exact with the Verilog)
    def _operand_consts(self, src, s, c):
        """-> (kind, S, C): kind 'const' (value C), 'in' (raw q 0..127) or 'node' (F-format)."""
        if src == self.n_in:
            return ("const", 0, int(round((s + c) * 2 ** F)))
        if src < self.n_in:
            return ("in", int(round(s * 2 ** (F + G) / 127)), int(round(c * 2 ** F)))
        return ("node", int(round(s * 2 ** G)), int(round(c * 2 ** F)))

    def _int_consts(self):
        self.ic = []
        for nd in self.nodes:
            self.ic.append((self._operand_consts(nd["a"], nd["s1"], nd["c1"]),
                            self._operand_consts(nd["b"], nd["s2"], nd["c2"])))
        # output: C + sum of terms; every term is an operand with offset 0, the offset C is separate
        self.oc = [([self._operand_consts(t["src"], t["s"], 0.0) for t in o["terms"]], int(round(o["c"] * 2 ** F)))
                   for o in self.outs]

    @staticmethod
    def _scale(kind, S, C, x):
        if kind == "const":
            return np.full_like(x, C) if hasattr(x, "shape") else C
        return ((S * x + (1 << (G - 1))) >> G) + C

    def forward_int(self, Q):
        """Q: (n, n_in) int 0..127. Returns (n, n_out) int -127..127 (output value x 127)."""
        Q = np.asarray(Q, dtype=np.int64)
        lim = int(CLAMP * 2 ** F)
        vals = {k: Q[:, k] for k in range(self.n_in)}
        vals[self.n_in] = np.zeros(len(Q), dtype=np.int64)
        for nd, (ka, kb) in zip(self.nodes, self.ic):
            u = self._scale(*ka, vals[nd["a"]])
            v = self._scale(*kb, vals[nd["b"]])
            if nd["op"] == "add":
                r = u + v
            elif nd["op"] == "mul":
                r = (u * v + (1 << (F - 1))) >> F
            elif nd["op"] == "min":
                r = np.minimum(u, v)
            else:
                r = np.maximum(u, v)
            vals[nd["id"]] = np.clip(r, -lim, lim)
        out = []
        for o, (tk, C) in zip(self.outs, self.oc):
            y = np.full(len(Q), C, dtype=np.int64)
            for t, k in zip(o["terms"], tk):
                y = y + self._scale(*k, vals[t["src"]])
            q = (y * 127 + (1 << (F - 1))) >> F
            out.append(np.clip(q, -127, 127))
        return np.stack(out, 1)

    def to_json(self, extra=None):
        d = dict(kind="opnet", F=F, G=G, clamp=CLAMP, ops=list(OPS), **self.st)
        d["outputs"] = self.outs
        d["int_consts"] = dict(nodes=[[list(a), list(b)] for a, b in self.ic],
                               outputs=[dict(terms=[list(k) for k in tk], C=C) for tk, C in self.oc])
        if extra:
            d.update(extra)
        return d

    @staticmethod
    def from_json(d):
        st = {k: d[k] for k in ("n_in", "in_names", "out_names", "nodes", "outputs")}
        return Equation(st)


# ====================================================================== the full training recipe
def fit_equation(X, Y, layers, rng, wiring="learned", k_terms=(16, 8), epochs=(30, 15, 8, 12), wout=None,
                 in_names=None, out_names=None, l1=1e-4, log=None):
    """soft (tau 1 -> 0.05) -> hard straight-through -> prune the output sums to k_terms[0] terms
    -> tune constants -> prune to k_terms[1] ... -> tune constants. Returns the OpNet."""
    quiet = log or (lambda s: None)
    net = OpNet(X.shape[1], layers, Y.shape[1], rng, in_names, out_names, wiring=wiring, head="sum", l1=l1)
    net.fit(X, Y, epochs[0], 3e-3, 1.0, 0.05, False, rng, wout=wout, log=quiet, tag="soft")
    net.fit(X, Y, epochs[1], 1.5e-3, 0.05, 0.05, True, rng, wout=wout, log=quiet, tag="hard")
    net.frozen = True
    sub = X[:40000], Y[:40000]
    for i, k in enumerate(k_terms):
        net.prune(*sub, k)
        ep = epochs[2] if i < len(k_terms) - 1 else epochs[3]
        net.fit(X, Y, ep, 1e-3, 0.05, 0.05, True, rng, wout=wout, log=quiet, tag=f"tune{k}")
    return net
