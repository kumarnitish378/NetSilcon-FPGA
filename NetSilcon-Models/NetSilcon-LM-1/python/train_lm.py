"""
Train NetSilcon-LM-1 (1.6 M parameters, runs from the RV96 SDRAM) on the LM-0 pump dialogue corpus, convert it to int8 (bit-exact with nslm.py),
and write the model file + report.

  1. float model (float32): embedding (42 x 16, kept in 0..1) -> 512 -> 1024 -> 1024 -> 42, ReLU, softmax CE
  2. int8: same per-layer scheme as NetSilcon-64x6 (int8 weights, int16 biases, one shift per layer)
  3. measures next-char accuracy (float and int8) and answers to test questions
usage: python train_lm.py [--epochs 6]  -> models/lm1/lm1.json, results/train_report.md, results/logs/
"""
import argparse, json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nslm
import grade as GR

ap = argparse.ArgumentParser()
ap.add_argument("--epochs", type=int, default=6)
ap.add_argument("--seed", type=int, default=0)
ap.add_argument("--load", action="store_true", help="skip training, load models/pump/float_params.npz")
ap.add_argument("--calib", default="", help="skip the calibration grid, e.g. 0.999,0.9999,0.99")
ap.add_argument("--qat-load", action="store_true", help="skip QAT, load models/lm1/qat_params.npz (with --load --calib)")
ap.add_argument("--qat-epochs", type=int, default=2, help="quantization-aware fine-tuning epochs (0 = off)")
args = ap.parse_args()
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, "..", "NetSilcon-LM-0", "python", "data")   # the LM-0 corpus, unchanged
LOGD = os.path.join(ROOT, "results", "logs"); os.makedirs(LOGD, exist_ok=True)
stamp = time.strftime("%Y%m%d_%H%M%S")
logf = open(os.path.join(LOGD, f"train_lm1_{stamp}.log"), "w")
csvf = open(os.path.join(LOGD, f"train_lm1_{stamp}.csv"), "w"); csvf.write("epoch,loss,val_acc_float\n")
def log(*a):
    s = " ".join(str(x) for x in a); print(s, flush=True); logf.write(s + "\n"); logf.flush()


def windows(text, blank_frac=0.0, rng=None):
    """All (context, next char) pairs. blank_frac of them get everything before the current
    'q:' line replaced by newlines, the state the FPGA starts a conversation in."""
    ids = np.array([0] * nslm.CTX + nslm.encode(text), dtype=np.int64)
    n = len(ids) - nslm.CTX
    idx = np.arange(n)[:, None] + np.arange(nslm.CTX)[None, :]
    X = ids[idx].copy()
    if blank_frac:
        # absolute index where the current dialogue ("q: ...") starts, for every position
        starts = np.zeros(len(ids), dtype=np.int64); cur = 0
        for k in range(nslm.CTX, len(ids)):
            if ids[k] == nslm.CH2I["q"] and ids[k - 1] == 0 and (k + 1 < len(ids) and ids[k + 1] == nslm.CH2I[":"]):
                cur = k
            starts[k] = cur
        tgt = np.arange(n) + nslm.CTX                     # absolute index of the predicted char
        qs = starts[np.maximum(tgt - 1, 0)]
        qs = np.where(ids[tgt] == nslm.CH2I["q"], tgt, qs)  # predicting a new 'q': blank all before it
        m = rng.random(n) < blank_frac
        X[m[:, None] & (idx < qs[:, None])] = 0
    return X, ids[nslm.CTX:]


tr_txt = open(os.path.join(DATA, "pump_train.txt")).read()
te_txt = open(os.path.join(DATA, "pump_test.txt")).read()
rng0 = np.random.default_rng(args.seed + 7)
Xtr, Ytr = windows(tr_txt, 0.3, rng0); Xte, Yte = windows(te_txt)
XteB, YteB = windows(te_txt, 1.0, rng0)   # every test window starts from a blank context
un_txt = open(os.path.join(DATA, "pump_unseen.txt")).read()
Xun, Yun = windows(un_txt)                   # questions worded in ways never seen in training
log(f"train {len(Ytr)} chars, test {len(Yte)} chars, params ~{nslm.V*8 + sum(a*b+b for a,b in zip(nslm.SIZES[:-1], nslm.SIZES[1:]))}")

rng = np.random.default_rng(args.seed)
S = nslm.SIZES
P = {"E": rng.uniform(0.2, 0.8, (nslm.V, nslm.EMB)).astype(np.float32)}
for l in range(nslm.NL):
    P[f"W{l}"] = rng.normal(0, np.sqrt(2 / S[l]), (S[l], S[l + 1])).astype(np.float32)
    P[f"b{l}"] = np.zeros(S[l + 1], dtype=np.float32)
M = {k: np.zeros_like(v) for k, v in P.items()}; Vv = {k: np.zeros_like(v) for k, v in P.items()}


def fwd(ctx):
    E = np.clip(P["E"], 0, 1)
    h = E[ctx].reshape(len(ctx), -1); hs = [h]
    for l in range(nslm.NL):
        h = h @ P[f"W{l}"] + P[f"b{l}"]
        if l < nslm.NL - 1: h = np.maximum(h, 0)
        hs.append(h)
    return hs


def softmax(z):
    e = np.exp(z - z.max(1, keepdims=True)); return e / e.sum(1, keepdims=True)


FP = os.path.join(ROOT, "models", "lm1", "float_params.npz"); os.makedirs(os.path.dirname(FP), exist_ok=True)
if args.load:
    P = dict(np.load(FP)); log("loaded float parameters", FP)
    for _ in range(args.epochs):          # same random state as after training: same calibration sample
        rng.permutation(len(Ytr))
t = 0; B = 256
for ep in range(1, (0 if args.load else args.epochs) + 1):
    perm = rng.permutation(len(Ytr)); tl = 0; nb = 0
    lr = 1e-3 * 0.5 * (1 + np.cos(np.pi * (ep - 1) / args.epochs))
    for i in range(0, len(perm), B):
        b = perm[i:i + B]; ctx = Xtr[b]; y = Ytr[b]; n = len(b)
        hs = fwd(ctx); p = softmax(hs[-1])
        tl += -np.log(p[np.arange(n), y] + 1e-9).mean(); nb += 1
        g = p; g[np.arange(n), y] -= 1; g /= n
        G = {}
        for l in reversed(range(nslm.NL)):
            G[f"W{l}"] = hs[l].T @ g; G[f"b{l}"] = g.sum(0)
            g = g @ P[f"W{l}"].T
            if l > 0: g = g * (hs[l] > 0)
        gE = np.zeros_like(P["E"])
        np.add.at(gE, ctx.reshape(-1), g.reshape(n * nslm.CTX, nslm.EMB))
        G["E"] = gE
        t += 1
        for k in P:
            M[k] = 0.9 * M[k] + 0.1 * G[k]; Vv[k] = 0.999 * Vv[k] + 0.001 * G[k] ** 2
            P[k] -= lr * (M[k] / (1 - 0.9 ** t)) / (np.sqrt(Vv[k] / (1 - 0.999 ** t)) + 1e-8)
        P["E"] = np.clip(P["E"], 0, 1)
    acc = (np.concatenate([fwd(Xte[i:i + 8192])[-1].argmax(1) for i in range(0, len(Xte), 8192)]) == Yte).mean()
    log(f"epoch {ep} loss {tl/nb:.4f} test next-char accuracy (float) {acc*100:.2f}%")
    csvf.write(f"{ep},{tl/nb:.5f},{acc:.5f}\n"); csvf.flush()

if not args.load: np.savez(FP, **P)
# ------------------------------------------------------------------ int8 conversion
def quantize(calib_ctx, q_act=0.9999, w_clip=1.0, q_out=0.999):
    Eq = np.clip(np.round(P["E"] * 127), 0, 127).astype(np.int64)
    a = Eq[calib_ctx].reshape(len(calib_ctx), -1)
    S_prev = 127.0; W_int, B_int, SH = [], [], []; KS, SIN = [], []
    for l in range(nslm.NL):
        Wf, bf = P[f"W{l}"].T, P[f"b{l}"]; last = l == nslm.NL - 1
        if not last:
            K = 127.0 / max(np.quantile(np.abs(Wf), w_clip), 1e-9)
            w = np.clip(np.round(Wf * K), -128, 127).astype(np.int64); b_real = K * S_prev * bf
            while np.abs(b_real).max() > 32767:
                K *= 0.5; w = np.clip(np.round(Wf * K), -128, 127).astype(np.int64); b_real = K * S_prev * bf
            b = np.round(b_real).astype(np.int64)
            while (np.abs(w).sum(1) * 127 + np.abs(b)).max() >= 1 << 23:      # sums must fit 24 bits, any input
                K *= 0.5; w = np.clip(np.round(Wf * K), -128, 127).astype(np.int64); b = np.round(K * S_prev * bf).astype(np.int64)
            acc = np.maximum(a @ w.T + b, 0); top = np.quantile(acc, q_act)
            s = 0
            while s < nslm.SHIFT_MAX and (top + (1 << s >> 1)) / (1 << s) > 127: s += 1
            S_prev = K * S_prev / (1 << s)
        else:
            # logits -> int8: scale so 99.9 % of |logit| <= 110, weights must fit int8
            zf = fwd(calib_ctx)[-1]
            target = 110.0 / max(np.quantile(np.abs(zf), q_out), 1e-6)   # int8 per float logit
            s = nslm.SHIFT_MAX
            while s > 0 and np.abs(Wf).max() * target * (1 << s) / S_prev > 127: s -= 1
            K = target * (1 << s) / S_prev
            w = np.clip(np.round(Wf * K), -128, 127).astype(np.int64)
            b = np.clip(np.round(K * S_prev * bf), -32768, 32767).astype(np.int64)
            assert (np.abs(w).sum(1) * 127 + np.abs(b)).max() < 1 << 23, "logit layer could overflow 24 bits"
            acc = a @ w.T + b
        W_int.append(w); B_int.append(b); SH.append(s); KS.append(K); SIN.append(S_prev if last else S_prev * (1 << s) / K)
        a = np.clip((acc + (1 << s >> 1)) >> s, 0 if not last else -128, 127)
    m = nslm.LM(Eq, W_int, B_int, SH)
    m.K, m.Sin, m.T = KS, SIN, KS[-1] * SIN[-1] / (1 << SH[-1])   # weight scales, input scales, int8 per logit
    return m


def build_int(K, Sin, SH):
    """integer model from the CURRENT float parameters with FIXED scales and shifts"""
    Eq = np.clip(np.round(np.clip(P["E"], 0, 1) * 127), 0, 127).astype(np.int64)
    W_int = [np.clip(np.round(P[f"W{l}"].T * K[l]), -128, 127).astype(np.int64) for l in range(nslm.NL)]
    B_int = [np.clip(np.round(K[l] * Sin[l] * P[f"b{l}"]), -32768, 32767).astype(np.int64) for l in range(nslm.NL)]
    return nslm.LM(Eq, W_int, B_int, SH)


def qat(lm0, epochs, Xv, Yv):
    """Quantization-aware fine-tuning: the forward pass is the exact integer model (round, int8 clip,
    shift, clamp, computed in float64), the backward pass treats rounding as identity
    (straight-through). Scales and shifts stay fixed, so the final integers are what was trained."""
    K, Sin, SH, T = lm0.K, lm0.Sin, lm0.S, lm0.T
    M2 = {k: np.zeros_like(v) for k, v in P.items()}; V2 = {k: np.zeros_like(v) for k, v in P.items()}
    best = ((lm0.forward(Xv).argmax(1) == Yv).mean(), lm0, -1); tq = 0
    log(f"QAT start: validation int8 {best[0]*100:.2f}%")
    for ep in range(epochs):
        perm = rng.permutation(len(Ytr)); tl = 0; nb = 0
        lr = 3e-4 * 0.5 * (1 + np.cos(np.pi * ep / epochs))
        for i in range(0, len(perm), 256):
            b = perm[i:i + 256]; ctx = Xtr[b]; y = Ytr[b]; n = len(b)
            x = np.round(np.clip(P["E"], 0, 1) * 127)[ctx].reshape(n, -1).astype(np.float32); xs = [x]; cache = []
            for l in range(nslm.NL):
                wq = np.clip(np.round(P[f"W{l}"].T * K[l]), -128, 127).astype(np.float32)
                bq = np.clip(np.round(K[l] * Sin[l] * P[f"b{l}"]), -32768, 32767)
                acc = x @ wq.T + bq; hid = l < nslm.NL - 1
                if hid: acc = np.maximum(acc, 0)
                v = np.floor((acc + (1 << SH[l] >> 1)) / (1 << SH[l]))
                lo = 0 if hid else -128
                gate = (v > lo) & (v < 127) if hid else (v >= -128) & (v <= 127)
                if hid: gate &= acc > 0
                x = np.clip(v, lo, 127); cache.append((wq, gate)); xs.append(x)
            z = x / T; pz = softmax(z)
            tl += -np.log(pz[np.arange(n), y] + 1e-9).mean(); nb += 1
            g = pz; g[np.arange(n), y] -= 1; g /= n; g = g / T
            G = {}
            for l in reversed(range(nslm.NL)):
                wq, gate = cache[l]
                ga = g * gate / (1 << SH[l])
                G[f"W{l}"] = K[l] * (ga.T @ xs[l]).T
                G[f"b{l}"] = K[l] * Sin[l] * ga.sum(0)
                g = ga @ wq
            gE = np.zeros_like(P["E"])
            np.add.at(gE, ctx.reshape(-1), 127 * g.reshape(n * nslm.CTX, nslm.EMB)); G["E"] = gE
            tq += 1
            for k in P:
                M2[k] = 0.9 * M2[k] + 0.1 * G[k]; V2[k] = 0.999 * V2[k] + 0.001 * G[k] ** 2
                P[k] -= lr * (M2[k] / (1 - 0.9 ** tq)) / (np.sqrt(V2[k] / (1 - 0.999 ** tq)) + 1e-8)
            P["E"] = np.clip(P["E"], 0, 1)
        cand = build_int(K, Sin, SH)
        va = (cand.forward(Xv).argmax(1) == Yv).mean()
        log(f"QAT epoch {ep+1} loss {tl/nb:.4f} validation int8 {va*100:.2f}%")
        csvf.write(f"qat{ep+1},{tl/nb:.5f},{va:.5f}\n"); csvf.flush()
        if va > best[0]: best = (va, cand, ep)
    return best[1]


# calibration search on a VALIDATION slice of the training text (the test set is not used)
calib = Xtr[rng.choice(len(Ytr), 20000, replace=False)]
vi = rng.choice(len(Ytr), 30000, replace=False); Xv, Yv = Xtr[vi], Ytr[vi]
best = None
if args.calib:
    qa_, wc_, qo_ = (float(v) for v in args.calib.split(","))
    cand = quantize(calib, qa_, wc_, qo_); va = (cand.forward(Xv).argmax(1) == Yv).mean()
    best = (va, cand, (qa_, wc_, qo_)); log(f"calibration given: {best[2]}, validation int8 {va*100:.2f}%")
for q_act in ((0.99, 0.995, 0.999, 0.9999) if not args.calib else ()):
    for w_clip in (1.0, 0.9999, 0.999):
        for q_out in (0.99, 0.999):
            cand = quantize(calib, q_act, w_clip, q_out)
            va = (cand.forward(Xv).argmax(1) == Yv).mean()
            log(f"  calib q_act={q_act} w_clip={w_clip} q_out={q_out}: validation int8 acc {va*100:.2f}%")
            if best is None or va > best[0]: best = (va, cand, (q_act, w_clip, q_out))
lm = best[1]; log(f"chosen calibration {best[2]} (validation {best[0]*100:.2f}%)")
pf = np.concatenate([fwd(Xte[i:i + 8192])[-1].argmax(1) for i in range(0, len(Xte), 8192)])   # float model, before QAT
acc_f = (pf == Yte).mean()
_c = build_int(lm.K, lm.Sin, lm.S)
assert all((a == b).all() for a, b in zip(_c.W + _c.B + [_c.E], lm.W + lm.B + [lm.E])), "build_int != quantize"
if args.qat_load:
    P = dict(np.load(os.path.join(ROOT, "models", "lm1", "qat_params.npz")))
    lm = build_int(lm.K, lm.Sin, lm.S)
    log(f"loaded QAT parameters: validation int8 {(lm.forward(Xv).argmax(1) == Yv).mean()*100:.2f}%")
elif args.qat_epochs:
    lm = qat(lm, args.qat_epochs, Xv, Yv)
    np.savez(os.path.join(ROOT, "models", "lm1", "qat_params.npz"), **P)
yq = lm.forward(Xte); acc_q = (yq.argmax(1) == Yte).mean()
agree = (yq.argmax(1) == pf).mean()
log(f"int8: shifts {lm.S}  params {lm.params()}  CRC-32 {lm.crc32():08X}")
log(f"test next-char accuracy: float {acc_f*100:.2f}%  int8 {acc_q*100:.2f}%  (int8 vs float agreement {agree*100:.2f}%)")
acc_qb = (lm.forward(XteB).argmax(1) == YteB).mean()
log(f"test next-char accuracy, conversation started from a blank context: int8 {acc_qb*100:.2f}%")
acc_un = (lm.forward(Xun).argmax(1) == Yun).mean()
log(f"next-char accuracy on held-out wordings (pump_unseen.txt): int8 {acc_un*100:.2f}%")
G = GR.grade(lm); log("answer grader (int8, blank context, 260 questions each):"); GR.report(G, log)

QUESTIONS = ["is the pump running?", "what is the pressure?", "flow rate?", "how full is the tank?",
             "motor temp?", "start the pump.", "stop the pump.", "any faults?", "next run?", "hello.",
             "what can you do?", "who are you?", "run time today?",
             # not in the corpus with this wording:
             "is the pump working?", "what is the water pressure?", "hi pump."]
qa = []
for qtext in QUESTIONS:
    ans, _ = lm.generate(f"q: {qtext}\n", max_chars=60)
    qa.append((qtext, ans.rstrip("\n")))
    log(f"  q: {qtext}\n  -> {ans.rstrip()}")

mdir = os.path.join(ROOT, "models", "lm1"); os.makedirs(mdir, exist_ok=True)
json.dump(lm.to_json("lm1", dict(test_acc_float=float(acc_f), test_acc_int8=float(acc_q), test_acc_int8_blank=float(acc_qb), unseen_acc_int8=float(acc_un),
                                  grade_seen=[G["seen"]["correct"], G["seen"]["total"]],
                                  grade_unseen=[G["unseen"]["correct"], G["unseen"]["total"]],
                                  epochs=args.epochs, seed=args.seed, qa=qa)),
          open(os.path.join(mdir, "lm1.json"), "w"))
rep = ["# LM-1 model: training report (auto-generated by train_lm.py)", "",
       f"- corpus: synthetic pump dialogues, train {len(Ytr):,} chars, test {len(Yte):,} chars",
       f"- parameters: {lm.params():,} (embedding 672 + weights + biases), shifts {lm.S}, CRC-32 `{lm.crc32():08X}`",
       f"- test next-char accuracy: float {acc_f*100:.2f} %, **int8 {acc_q*100:.2f} %**, int8 vs float {agree*100:.2f} %",
       f"- test next-char accuracy when every conversation starts from a blank context (as on the FPGA): int8 {acc_qb*100:.2f} %",
       f"- next-char accuracy on held-out wordings: int8 {acc_un*100:.2f} %",
       f"- **answer grader** (blank context, answer must be valid for the question's topic): "
       f"seen wordings {G['seen']['correct']}/{G['seen']['total']} ({100*G['seen']['correct']/G['seen']['total']:.1f} %), "
       f"held-out wordings {G['unseen']['correct']}/{G['unseen']['total']} ({100*G['unseen']['correct']/G['unseen']['total']:.1f} %)",
       "", "| topic | seen | held-out |", "|---|---|---|"] + [
       f"| {t} | {G['seen']['per_topic'][t][0]}/{G['seen']['per_topic'][t][1]} | {G['unseen']['per_topic'][t][0]}/{G['unseen']['per_topic'][t][1]} |"
       for t in G["seen"]["per_topic"]] + ["",
       "", "## Answers of the int8 model (greedy, same as the FPGA)", "", "| question | answer |", "|---|---|"]
rep += [f"| {q} | {a} |" for q, a in qa]
open(os.path.join(ROOT, "results", "train_report.md"), "w").write("\n".join(rep) + "\n")
log("wrote models/lm1/lm1.json and results/train_report.md")
