"""
Make a trained equation cheaper in hardware: every scale constant becomes a sum of at most K signed
powers of two (a "shift-and-add" constant, no multiplier), offsets snap to the 10-bit grid, and the
constants are tuned again with the structure frozen (straight-through quantization).

    python3 short_constants.py drive --k 2        -> models/drive/drive_opnet_k2.json + test drives
    python3 short_constants.py rover --k 2        -> models/rover/rover_opnet_k2.json + test drives
"""
import argparse
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import opnet as O  # noqa: E402

LAYERS = {"drive": [32, 32, 16], "rover": [48, 48, 32, 16]}
LOG = []


def log(s):
    print(s, flush=True)
    LOG.append(s)


def data(task):
    if task == "drive":
        import train_drive as TD
        M = np.load(os.path.join(HERE, "data", "drive_M.npy"))
        Y = np.array([TD.EXPERT.act(m) for m in M]) if not os.path.exists(os.path.join(HERE, "data", "drive_Y.npy")) \
            else np.load(os.path.join(HERE, "data", "drive_Y.npy"))
        import rover_drive as R
        return R.to_q(M) / 127.0, Y, [1.5, 1]
    import rover_data as RD
    D = RD.poses()
    vis = os.path.join(RD.DATA, "visited_opnet.npy")
    if os.path.exists(vis):
        D = np.vstack([D, np.load(vis)])
    return RD.tr64.to_q(D) / 127.0, RD.r6.teacher(D), [1, 1.5]


def tune(eq, X, Y, w, k, epochs, seed):
    rng = np.random.default_rng(seed)
    net = O.OpNet.from_equation(eq, LAYERS[TASK], rng)
    net.csd_k = k
    before = np.abs(np.clip(net.forward(X[:20000], 0.05, True), -1, 1) - Y[:20000]).mean(0)
    net.fit(X, Y, epochs, 5e-4, 0.05, 0.05, True, rng, wout=w, log=lambda s: None)
    net.finalize_constants()
    net.csd_k = 0
    new = O.Equation(net.structure())
    after = np.abs(new.forward_float(X[:20000]) - Y[:20000]).mean(0)
    return new, before, after


def test_drive(eq):
    import rover_drive as R
    import train_drive as TD
    pol = TD.EqPolicy(eq)
    rows = []
    for name, kw, n, s0 in [("50 random missions", {}, 50, 900000), ("50 random, 300 kg", dict(mass=300.0), 50, 910000),
                            ("50 random, slopes 12 %", dict(slope_amp=0.12), 50, 920000), ("50 random, 3x noise", dict(noise=3.0), 50, 930000),
                            ("square", dict(kind="square"), 10, 940000), ("zigzag", dict(kind="zigzag"), 10, 950000)]:
        res = []
        for i in range(n):
            kk = dict(kw); kk.setdefault("noise", 1.0)
            res.append(R.run(pol, np.random.default_rng(s0 + i), **kk))
        rows.append(f"  {name:24s} done {sum(r['done'] for r in res):3d}/{n:<3d} cross-track {np.mean([r['ct_mean'] for r in res]):.3f} m"
                    f"  max {np.max([r['ct_max'] for r in res]):.2f}  speed err {np.mean([r['speed_err'] for r in res]):.3f}")
    return rows


def test_rover(eq):
    import rover_data as RD
    from train_rover_opnet import EqChip
    r6 = RD.r6
    rows = []
    for name, worlds, runs in [("4 worlds x 20 starts, supervisor on", r6.rs.WORLDS, 20),
                               ("40 unseen worlds, supervisor on", [f"rand{900000 + i}" for i in range(40)], 1)]:
        _, tot = r6.batch(EqChip(eq), worlds, runs, 120, unstick=True, quiet=True)
        rows.append(f"  {name:38s} crashes {tot['crashed']}/{tot['drives']}  stuck {tot['stuck']}/{tot['drives']}  avg {tot['avg_m']:.1f} m")
    return rows


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("task", choices=["drive", "rover"])
    ap.add_argument("--k", type=int, default=2)
    ap.add_argument("--epochs", type=int, default=15)
    a = ap.parse_args()
    TASK = a.task
    src = os.path.join(ROOT, "models", a.task, f"{a.task}_opnet.json")
    d = json.load(open(src))
    eq = O.Equation.from_json(d)
    X, Y, w = data(a.task)
    new, before, after = tune(eq, X, Y, w, a.k, a.epochs, 7)
    base = np.abs(eq.forward_float(X[:20000]) - Y[:20000]).mean(0)
    log(f"{a.task}: constants -> at most {a.k} powers of two each")
    log(f"  MAE vs teacher on 20,000 samples: original {base.round(4)}, rounded before tuning {before.round(4)}, after tuning {after.round(4)}")
    Q = np.round(np.array([t["x"] for t in d["test_vectors"]]))
    out = dict(d)
    st = new.to_json()
    for key in ("nodes", "outputs", "int_consts"):
        out[key] = st[key]
    out["program"] = new.program().split("\n")
    out["constants"] = f"every scale is a sum of at most {a.k} signed powers of two (python/short_constants.py)"
    out["test_vectors"] = [{"x": x.tolist(), "y": y.tolist()} for x, y in zip(Q.astype(int), new.forward_int(Q.astype(int)))]
    dst = os.path.join(ROOT, "models", a.task, f"{a.task}_opnet_k{a.k}.json")
    json.dump(out, open(dst, "w"), indent=1)
    log(f"  saved {os.path.relpath(dst, ROOT)}")
    rows = test_drive(new) if a.task == "drive" else test_rover(new)
    log("  closed-loop tests (same seeds as before):")
    for r in rows:
        log(r)
    with open(os.path.join(ROOT, "results", f"short_constants_{a.task}_k{a.k}.txt"), "w") as f:
        f.write("\n".join(LOG) + "\n")
