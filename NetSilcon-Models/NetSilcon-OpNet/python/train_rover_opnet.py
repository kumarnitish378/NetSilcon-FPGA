"""
Train an operator network (an equation, no weight matrix) to drive the rover, with exactly the
same teacher, data recipe, test split and "action agreement" measure as the NetSilcon-64x6 rover
network (22,928 parameters), so the two can be compared fairly.

    python3 train_rover_opnet.py                       train (several restarts), write models/rover/rover_opnet.json
    python3 train_rover_opnet.py --dagger 2            + 2 rounds: the equation drives, the teacher relabels

inputs : 16 LiDAR sectors, q = 0..127 (0..4 m from the body edge); the equation sees x = q / 127
outputs: speed, steering, value -1..+1 (chip output = value x 127)
"""
import argparse
import json
import multiprocessing as mp
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import opnet as O  # noqa: E402
import rover_data as RD  # noqa: E402

r6, tr64 = RD.r6, RD.tr64
OUT = os.path.join(ROOT, "models", "rover", "rover_opnet.json")
VISITED = os.path.join(RD.DATA, "visited_opnet.npy")
IN_NAMES = [f"S{k:02d}" for k in range(16)]
LOG = []


def log(s):
    print(s, flush=True)
    LOG.append(s)


def agreement(pred, Y):
    e = np.abs(pred - Y)
    agree = (np.sign(np.round(pred[:, 0] * 5)) == np.sign(np.round(Y[:, 0] * 5))) & (e[:, 1] < 0.2)
    return float(agree.mean()), float(e[:, 0].mean()), float(e[:, 1].mean())


def train_one(args):
    seed, layers, X, Y, Xte, Yte, ep, k_terms = args
    rng = np.random.default_rng(seed)
    wiring = "random" if seed % 2 else "learned"
    net = O.fit_equation(X, Y, layers, rng, wiring, k_terms, ep, [1, 1.5], IN_NAMES, ["speed", "steering"])
    eq = O.Equation(net.structure())
    acc = agreement(eq.forward_float(Xte), Yte)
    return seed, acc, eq.st, drive_score(eq)


def drive_score(eq, n=8):
    """Closed-loop check used to pick the best restart: 8 drives of 60 s in random TRAINING worlds
    (seeds 0..99999, never the test worlds), supervisor and safety stop on.
    Score = mean metres - 20 per crash - 10 per stuck drive."""
    rng = np.random.default_rng(7)
    chip = EqChip(eq)
    tot = 0.0
    for _ in range(n):
        r = r6.drive(chip, f"rand{int(rng.integers(0, 99999))}", seconds=60, seed=int(rng.integers(0, 1000)), unstick=True)
        tot += r["metres"] - 20 * r["crashed"] - 10 * (r["stuck"] > 0)
    return tot / n


def build(a, round_tag):
    rng = np.random.default_rng(a.seed)
    D = RD.poses(a.worlds, a.per_world)
    if os.path.exists(VISITED):
        V = np.load(VISITED)
        log(f"plus {len(V)} situations the equation met while driving (DAgger)")
        D = np.vstack([D, V])
    Y = r6.teacher(D)
    Xq = tr64.to_q(D)
    X = Xq / 127.0
    n_test = len(X) // 10
    perm = rng.permutation(len(X))
    te, tr = perm[:n_test], perm[n_test:]
    log(f"[{round_tag}] training on {len(tr)} scans, testing on {len(te)}; layers {a.layers}, "
        f"{a.restarts} restarts, epochs soft/hard/tune/final {a.epochs}, output terms {a.terms}")
    t = time.time()
    jobs = [(a.seed * 100 + r, a.layers, X[tr], Y[tr], X[te], Y[te], a.epochs, a.terms) for r in range(a.restarts)]
    with mp.Pool(a.procs) as pool:
        res = pool.map(train_one, jobs)
    res.sort(key=lambda r: -r[3])
    for seed, acc, st, sc in res:
        log(f"  restart seed {seed} ({'random' if seed % 2 else 'learned'} wiring): agreement {acc[0] * 100:5.1f} %  speed MAE {acc[1]:.3f}  "
            f"steering MAE {acc[2]:.3f}  live nodes {len(st['nodes'])}  drive score {sc:.1f}")
    seed, acc, st, _ = res[0]
    eq = O.Equation(st)
    qi = eq.forward_int(Xq[te])
    acc_i = agreement(qi / 127.0, Y[te])
    acc_fi = agreement(qi / 127.0, eq.forward_float(X[te]))
    log(f"best: seed {seed}, {len(st['nodes'])} live nodes {eq.op_counts()} ({time.time() - t:.0f} s)")
    log(f"  float equation vs teacher: agreement {acc[0] * 100:.1f} %  speed MAE {acc[1]:.3f}  steering MAE {acc[2]:.3f}")
    log(f"  integer (hardware) equation vs teacher: agreement {acc_i[0] * 100:.1f} %  speed MAE {acc_i[1]:.3f}  "
        f"steering MAE {acc_i[2]:.3f}")
    log(f"  integer vs float equation: agreement {acc_fi[0] * 100:.1f} %, steering MAE {acc_fi[2]:.4f}")
    edge = np.array([[0] * 16, [127] * 16] + [[127] * 7 + [10, 10] + [127] * 7] +
                    [[20] * 16] + [[127 if k in (3, 4, 5) else 15 for k in range(16)]])
    Xg = np.vstack([edge, Xq[te][:995]]).astype(np.int64)
    Yg = eq.forward_int(Xg)
    d = eq.to_json(dict(
        name="rover_opnet", title="Rover driver as a learned equation (16 LiDAR sectors -> speed, steering)",
        teacher="NetSilcon-64x6/python/rover_sim/rover64.py teacher()",
        training=dict(scans=int(len(tr)), layers=a.layers, restarts=a.restarts, epochs=a.epochs, seed=int(seed)),
        accuracy_float=round(acc[0], 4), accuracy_int=round(acc_i[0], 4),
        program=eq.program().split("\n"),
        test_vectors=[{"x": x.tolist(), "y": y.tolist()} for x, y in zip(Xg, Yg)]))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        json.dump(d, f, indent=1)
    log(f"saved {os.path.relpath(OUT, ROOT)} ({len(Xg)} golden vectors)")
    log("program:\n" + eq.program())
    return eq


class EqChip:
    """Same interface as the 64x6 simulator's chips: run(q16) -> [speed_q, steer_q, 0 ...]."""

    def __init__(self, eq, name="rover operator network"):
        self.eq, self.name, self.crc = eq, name, 0

    def run(self, q):
        y = self.eq.forward_int(np.array([q]))[0]
        return [int(y[0]), int(y[1])] + [0] * 14


def dagger(eq, n_worlds, rng):
    chip = EqChip(eq)
    met = []
    for _ in range(n_worlds):
        r6.drive(chip, f"rand{int(rng.integers(0, 99999))}", seconds=60, seed=int(rng.integers(0, 1000)),
                 unstick=True, collect=met)
    met = np.array(met)
    old = np.load(VISITED) if os.path.exists(VISITED) else np.zeros((0, 16))
    allv = np.vstack([old, met])
    np.save(VISITED, allv)
    log(f"DAgger: drove {n_worlds} random training worlds, {len(met)} new situations (total {len(allv)})")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--layers", type=int, nargs="+", default=[48, 48, 32, 16])
    ap.add_argument("--epochs", type=int, nargs=4, default=[30, 15, 8, 12])
    ap.add_argument("--terms", type=int, nargs="+", default=[24, 12], help="terms per output sum, pruning steps")
    ap.add_argument("--restarts", type=int, default=6)
    ap.add_argument("--procs", type=int, default=2)
    ap.add_argument("--worlds", type=int, default=600)
    ap.add_argument("--per-world", type=int, default=250)
    ap.add_argument("--seed", type=int, default=64)
    ap.add_argument("--dagger", type=int, default=0)
    ap.add_argument("--dagger-worlds", type=int, default=40)
    ap.add_argument("--fresh", action="store_true")
    ap.add_argument("--log", default=os.path.join(ROOT, "results", "train_rover_opnet.txt"))
    a = ap.parse_args()
    if a.fresh and os.path.exists(VISITED):
        os.remove(VISITED)
    eq = build(a, "round 0")
    for r in range(a.dagger):
        log(f"=== DAgger round {r + 1}")
        dagger(eq, a.dagger_worlds, np.random.default_rng(1000 + r))
        eq = build(a, f"round {r + 1}")
    with open(a.log, "w") as f:
        f.write("\n".join(LOG) + "\n")
