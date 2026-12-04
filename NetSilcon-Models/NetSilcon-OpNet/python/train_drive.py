"""
Learn the rover's waypoint-driving law as an EQUATION (operator network), and, for a fair
comparison, as a normal int8 network for the existing NetSilcon-64x6 chip. Both learn from the
same ArduPilot-Rover-style expert (rover_drive.Expert) with the same data and DAgger rounds.

    python3 train_drive.py                 data (expert + 2 DAgger rounds) -> OpNet restarts -> 64x6 MLP
    python3 train_drive.py --eval-only     only the test drives of the saved models

Writes models/drive/drive_opnet.json, models/drive/drive_64x6.json, results/train_drive.txt,
results/results_drive.txt.
"""
import argparse
import json
import math
import multiprocessing as mp
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import opnet as O  # noqa: E402
import rover_data as RD  # noqa: E402  (also puts the 64x6 model code on the path)
import rover_drive as R  # noqa: E402
import ns64  # noqa: E402
import train_rover as tr64  # noqa: E402

OUT_DIR = os.path.join(ROOT, "models", "drive")
LOG = []
EXPERT = R.Expert()
EXPERT.FF, EXPERT.KP_V, EXPERT.KI_V = 0.02, 0.4, 0.15


def log(s):
    print(s, flush=True)
    LOG.append(s)


# ---------------------------------------------------------------- policies on the chip codes
class EqPolicy:
    """The equation in integer (hardware) maths: measured inputs -> 8-bit codes -> equation -> outputs."""

    def __init__(self, eq):
        self.eq = eq

    def __call__(self, meas):
        y = self.eq.forward_int(R.to_q(meas)[None])[0]
        return y[0] / 127.0, y[1] / 127.0


def split_q(q):
    """Signed codes -127..127 -> 16 unsigned codes 0..127 for the 64x6 chip: (x+, x-) per input, 4 zeros."""
    q = np.atleast_2d(q)
    out = np.zeros((len(q), 16), dtype=np.int64)
    out[:, 0:12:2] = np.maximum(q, 0)
    out[:, 1:12:2] = np.maximum(-q, 0)
    return out


class Ns64Policy:
    def __init__(self, net):
        self.net = net

    def __call__(self, meas):
        y = self.net.forward(split_q(R.to_q(meas)))[0]
        return y[0] / 127.0, y[1] / 127.0


def expert_policy(meas):
    return EXPERT.act(meas)


# ---------------------------------------------------------------- data
def collect(policy, n, seed, beta=1.0):
    """Drive n random training missions (seeds < 900000); with prob. beta per step the expert drives."""
    rng = np.random.default_rng(seed)
    met = []

    def mixed(meas):
        return expert_policy(meas) if rng.random() < beta else policy(meas)
    for _ in range(n):
        R.run(mixed, rng, noise=1.0, collect=met)
    M = np.array(met)
    Y = np.array([EXPERT.act(m) for m in M])
    return M, Y


def scores(policy, n=10, seed=7):
    """Closed-loop score on random TRAINING missions: mean cross-track error, +5 per mission not done."""
    rng = np.random.default_rng(seed)
    tot = 0.0
    for _ in range(n):
        r = R.run(policy, rng, noise=1.0)
        tot += r["ct_mean"] + r["speed_err"] + 5 * (not r["done"])
    return tot / n


# ---------------------------------------------------------------- operator network restarts
def train_one(args):
    seed, layers, X, Y, Xte, Yte, ep, k_terms = args
    rng = np.random.default_rng(seed)
    wiring = "random" if seed % 2 else "learned"
    net = O.fit_equation(X, Y, layers, rng, wiring, k_terms, ep, [1.5, 1], R.IN_NAMES, R.OUT_NAMES)
    eq = O.Equation(net.structure())
    mae = np.abs(eq.forward_float(Xte) - Yte).mean(0)
    return seed, mae, eq.st, scores(EqPolicy(eq))


def train_opnet(X, Y, Xte, Yte, a):
    jobs = [(a.seed * 100 + r, a.layers, X, Y, Xte, Yte, a.epochs, a.terms) for r in range(a.restarts)]
    with mp.Pool(a.procs) as pool:
        res = pool.map(train_one, jobs)
    res.sort(key=lambda r: r[3])
    for seed, mae, st, sc in res:
        log(f"  restart {seed} ({'random' if seed % 2 else 'learned'} wiring): steer MAE {mae[0]:.3f}  thr MAE {mae[1]:.3f}  live nodes {len(st['nodes'])}  "
            f"drive score {sc:.3f} (lower is better)")
    return O.Equation(res[0][2]), res[0][0]


# ---------------------------------------------------------------- 64x6 network (existing chip shape)
def train_64x6(X, Y, Xte, Yte, rng, epochs):
    Xq = split_q(np.round(X * 127).astype(np.int64))
    mlp = tr64.MLP(rng)
    mlp.train(Xq / 127.0, Y, epochs=epochs, rng=rng, wsteer=1.0)
    net = tr64.quantize(mlp, Xq[:20000])
    yq = net.forward(split_q(np.round(Xte * 127).astype(np.int64)))[:, :2] / 127.0
    log(f"  64x6 int8 network: steer MAE {np.abs(yq[:, 0] - Yte[:, 0]).mean():.3f}  "
        f"thr MAE {np.abs(yq[:, 1] - Yte[:, 1]).mean():.3f}  shifts {net.S}")
    return net


# ---------------------------------------------------------------- test drives (never trained on)
def evaluate(policies):
    tests = [("50 random missions", dict(kind="random"), 50, 900000),
             ("50 random, 300 kg (full payload)", dict(kind="random", mass=300.0), 50, 910000),
             ("50 random, steep slopes +-12 %", dict(kind="random", slope_amp=0.12), 50, 920000),
             ("50 random, 3x sensor noise", dict(kind="random", noise=3.0), 50, 930000),
             ("square 30 m, 10 starts", dict(kind="square"), 10, 940000),
             ("zigzag, 10 starts", dict(kind="zigzag"), 10, 950000)]
    lines = []
    for name, kw, n, s0 in tests:
        lines.append(f"\n{name}")
        lines.append(f"  {'driver':28s} {'done':>6s} {'cross-track mean':>17s} {'max':>7s} {'speed err':>10s} {'time':>7s}")
        for pname, pol in policies:
            res = []
            for i in range(n):
                kk = dict(kw)
                kk.setdefault("noise", 1.0)
                res.append(R.run(pol, np.random.default_rng(s0 + i), **kk))
            lines.append(f"  {pname:28s} {sum(r['done'] for r in res):3d}/{n:<3d}"
                         f" {np.mean([r['ct_mean'] for r in res]):14.3f} m {np.max([r['ct_max'] for r in res]):6.2f}"
                         f" {np.mean([r['speed_err'] for r in res]):9.3f} {np.mean([r['time'] for r in res]):6.1f}s")
            print(lines[-1], flush=True)
    return lines


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layers", type=int, nargs="+", default=[32, 32, 16])
    ap.add_argument("--epochs", type=int, nargs=4, default=[30, 15, 8, 12])
    ap.add_argument("--terms", type=int, nargs="+", default=[16, 8], help="terms per output sum, pruning steps")
    ap.add_argument("--restarts", type=int, default=6)
    ap.add_argument("--procs", type=int, default=2)
    ap.add_argument("--seed", type=int, default=6)
    ap.add_argument("--missions", type=int, default=300)
    ap.add_argument("--dagger", type=int, default=2)
    ap.add_argument("--mlp-epochs", type=int, default=60)
    ap.add_argument("--eval-only", action="store_true")
    a = ap.parse_args()
    os.makedirs(OUT_DIR, exist_ok=True)
    p_op, p_64 = os.path.join(OUT_DIR, "drive_opnet.json"), os.path.join(OUT_DIR, "drive_64x6.json")
    if not a.eval_only:
        t0 = time.time()
        M, Y = collect(expert_policy, a.missions, 1)
        log(f"expert drives: {a.missions} random training missions, {len(M)} samples")
        rng = np.random.default_rng(a.seed)
        eq = net = None
        for rnd in range(a.dagger + 1):
            if rnd:
                beta = 0.5 ** rnd
                Mo, Yo = collect(EqPolicy(eq), a.missions // 2, 100 + rnd, beta)
                Mn, Yn = collect(Ns64Policy(net), a.missions // 2, 200 + rnd, beta)
                M, Y = np.vstack([M, Mo, Mn]), np.vstack([Y, Yo, Yn])
                log(f"DAgger round {rnd} (expert share {beta:.2f}): +{len(Mo)} (equation drives) "
                    f"+{len(Mn)} (64x6 drives) -> {len(M)} samples")
            X = R.to_q(M) / 127.0
            perm = rng.permutation(len(X))
            te, tr = perm[:len(X) // 10], perm[len(X) // 10:]
            log(f"[round {rnd}] operator network {a.layers}, {a.restarts} restarts")
            eq, seed = train_opnet(X[tr], Y[tr], X[te], Y[te], a)
            log(f"  picked restart {seed}: {len(eq.nodes)} live nodes {eq.op_counts()}")
            log(f"[round {rnd}] NetSilcon-64x6 network")
            net = train_64x6(X[tr], Y[tr], X[te], Y[te], rng, a.mlp_epochs)
        Xq = R.to_q(M[te])
        qi = eq.forward_int(Xq)
        mae_i = np.abs(qi / 127.0 - Y[te]).mean(0)
        log(f"final equation, integer maths vs expert: steer MAE {mae_i[0]:.3f}  thr MAE {mae_i[1]:.3f}")
        edge = np.array([[0] * 6, [127] * 6, [-127] * 6, [127, -127, 127, -127, 127, -127]])
        Xg = np.vstack([edge, Xq[:996]]).astype(np.int64)
        d = eq.to_json(dict(name="drive_opnet", title="Rover waypoint driving law as a learned equation",
                            expert="python/rover_drive.py Expert (L1 steering + speed PI)",
                            input_scale=list(R.IN_SCALE), program=eq.program().split("\n"),
                            test_vectors=[{"x": x.tolist(), "y": y.tolist()} for x, y in zip(Xg, eq.forward_int(Xg))]))
        json.dump(d, open(p_op, "w"), indent=1)
        Xg16 = split_q(Xg)
        dn = ns64.to_json(net, "drive_64x6", "Rover waypoint driving law, 64x6 network (inputs split +/-)", dict(
            kind="regression", inputs="6 signed inputs split into (x+, x-) pairs, codes 0..127; 4 unused",
            outputs=["steer", "thr"] + [f"unused{k}" for k in range(2, 16)],
            test_vectors=[{"x": x.tolist(), "y": y.tolist()} for x, y in zip(Xg16, net.forward(Xg16))]))
        json.dump(dn, open(p_64, "w"), separators=(",", ":"))
        log(f"saved {os.path.relpath(p_op, ROOT)} and {os.path.relpath(p_64, ROOT)} ({time.time() - t0:.0f} s)")
        log("equation:\n" + eq.program())
        with open(os.path.join(ROOT, "results", "train_drive.txt"), "w") as f:
            f.write("\n".join(LOG) + "\n")
    eq = O.Equation.from_json(json.load(open(p_op)))
    net = ns64.from_json(json.load(open(p_64)))
    lines = evaluate([("expert (L1 + speed PI)", expert_policy), (f"equation ({len(eq.nodes)} nodes, int)", EqPolicy(eq)),
                      ("64x6 network (int8)", Ns64Policy(net))])
    with open(os.path.join(ROOT, "results", "results_drive.txt"), "w") as f:
        f.write("Test drives, seeds 900000+ (never used in training). Sensor noise 1x unless stated.\n")
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
