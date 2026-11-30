"""Change-driven (delta) inference study for NetSilcon-64x6. Simulation only.

Idea: a sensor-driven network sees almost the same input at every step. Keep each layer's
accumulators from the previous step and add W[:, j] * (new_j - old_j) only for the inputs j
that changed. With integer maths this is EXACT: the accumulator is a sum, so updating it with
the differences gives the same number as recomputing it. A layer whose inputs did not change
at all is skipped, and so is everything after it.

Cost model = the NetSilcon-64x6 engine: a layer streams one input per clock into 64 MAC lanes,
so a full layer costs N_in + 4 clocks (448 per inference). The delta engine costs
(changed inputs + 4) clocks per layer that has any change, plus a 2-clock compare per layer.

Part A: exact delta on recorded drives (maze model in 20 test mazes).
Part B: thresholded delta (ignore input changes of at most T steps of 127), the approximate
        version used in the delta-network literature: how many decisions change, and does the
        rover still solve the mazes?

    python delta_study.py            # writes results/logs/<date_time>_delta.log
"""
import datetime
import json
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(ROOT, "python", "maze_sim"))
import maze_sim as M  # noqa: E402

r6, ns64 = M.r6, M.ns64
OVH, CMP = 4, 2


class Recorder:
    """Wraps a driver and records every input vector it is asked about."""

    def __init__(self, inner):
        self.inner, self.name, self.X = inner, inner.name, []

    def run(self, q):
        self.X.append(list(q))
        return self.inner.run(q)


class DeltaNet:
    """Change-driven int8 inference with the exact maths of ns64.Net. T = input threshold (0 = exact)."""
    name = "delta"

    def __init__(self, net, T=0):
        self.net, self.T = net, T
        self.reset()

    def reset(self):
        self.prev_in = None
        self.acc = [None] * ns64.NL
        self.act = [None] * ns64.NL
        self.clocks, self.full_clocks, self.steps, self.macs, self.full_macs = 0, 0, 0, 0, 0

    def step(self, x):
        n = self.net
        x = np.asarray(x, dtype=np.int64)
        if self.prev_in is None:                       # first step: full computation
            ref = x.copy()
        else:
            ref = self.prev_in.copy()
            ch = np.abs(x - ref) > self.T
            ref[ch] = x[ch]
        a_new, a_old = ref, self.prev_in
        clocks = 0
        for l in range(ns64.NL):
            hidden = l < ns64.NL - 1
            if a_old is None:
                acc = n.W[l] @ a_new + n.B[l]
                nch = len(a_new)
            else:
                d = a_new - a_old
                idx = np.nonzero(d)[0]
                nch = len(idx)
                acc = self.acc[l] + (n.W[l][:, idx] @ d[idx] if nch else 0)
            clocks += (nch + OVH if nch else 0) + CMP
            self.macs += nch * n.W[l].shape[0]
            self.full_macs += n.W[l].size
            self.acc[l] = acc
            s = n.S[l]
            y = ((np.maximum(acc, 0) if hidden else acc) + ((1 << (s - 1)) if s else 0)) >> s
            out = np.clip(y, 0, 127) if hidden else np.clip(y, -128, 127)
            a_old = self.act[l]
            self.act[l] = out
            a_new = out
            if a_old is not None and nch == 0:
                # nothing changed in this layer: later layers keep their values, skip them
                for k in range(l + 1, ns64.NL):
                    clocks += CMP
                    self.full_macs += n.W[k].size
                break
        self.prev_in = ref
        self.clocks += clocks
        self.full_clocks += 448
        self.steps += 1
        return self.act[-1].tolist()

    def run(self, q):
        return self.step(q)


class Tee:
    def __init__(self, path):
        self.f = open(path, "w", encoding="utf-8")

    def __call__(self, s=""):
        print(s, flush=True)
        self.f.write(s + "\n"); self.f.flush()


def record_maze(net_driver, n):
    seqs = []
    for nx, ny, cell, secs in M_SETS[:2]:
        for s in range(n):
            rec = Recorder(net_driver)
            segs = M.make_maze(nx, ny, cell, 1000 + s)[0]
            M.run(rec, segs, nx, ny, cell, secs, s)
            seqs.append(np.array(rec.X))
    return seqs


def main():
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    log = Tee(os.path.join(ROOT, "results", "logs", f"{stamp}_delta.log"))
    log(f"NetSilcon-64x6 change-driven (delta) inference study {stamp}  (simulation)")
    log(f"cost model: full layer = N_in + {OVH} clocks (448 per inference); delta layer = changed inputs + {OVH}, "
        f"+ {CMP} clocks compare per layer; an unchanged layer ends the pass")
    maze_net = ns64.from_json(json.load(open(M.MAZE_MODEL)))
    t0 = time.time()

    # ---- Part A: exact delta on recorded maze drives
    seqs = record_maze(M.MazeNet(maze_net), 10)
    X = np.concatenate(seqs)
    log(f"\nPart A, exact delta: {len(seqs)} test mazes (4x4 and 6x6), {len(X)} decisions of the maze model, 20 Hz")
    frac_in = np.mean([np.mean(np.any(s[1:] != s[:-1], axis=1)) for s in seqs])
    per_in = np.mean(np.concatenate([np.sum(s[1:] != s[:-1], axis=1) for s in seqs]))
    log(f"  steps where any input changed: {frac_in * 100:.1f} %   inputs changed per step: {per_in:.2f} of 16")
    dn = DeltaNet(maze_net, 0)
    bad = clocks = steps = macs = full_macs = 0
    for s in seqs:
        dn.reset()
        full = maze_net.forward(s)
        for k, x in enumerate(s):
            bad += dn.step(x) != full[k].tolist()
        clocks += dn.clocks; steps += dn.steps; macs += dn.macs; full_macs += dn.full_macs
    log(f"  exactness: {len(X)} delta answers vs full recomputation: {bad} different")
    log(f"  clocks: {clocks / steps:.1f} per decision vs 448 full ({clocks / steps / 448 * 100:.1f} %), "
        f"MACs {macs / full_macs * 100:.1f} % of full")
    # where the work goes
    A = DeltaNet(maze_net, 0); per_layer = np.zeros(ns64.NL); steps = 0
    for s in seqs:
        A.reset(); prev = None
        for x in s:
            _, acts, _ = maze_net.forward(x[None], trace=True)
            cur = [x] + [a[0] for a in acts[:-1]]
            if prev is not None:
                per_layer += [np.sum(c != p) for c, p in zip(cur, prev)]
                steps += 1
            prev = cur
    log("  changed inputs per layer per step: " + "  ".join(f"L{l + 1} {per_layer[l] / steps:.1f}/{ns64.SIZES[l]}" for l in range(ns64.NL)))

    # ---- Part B: thresholded delta, closed loop in mazes
    log(f"\nPart B, thresholded delta (approximate): input changes of at most T are ignored; the maze model drives")
    log(f"  {'T':>3s}  {'clocks/decision':>16s}  {'vs full':>8s}  {'solved':>7s}  {'crashes':>7s}  {'avg time':>8s}")
    for T in (0, 1, 2, 4, 8):
        res, dn = [], DeltaNet(maze_net, T)
        clocks = steps = 0
        for nx, ny, cell, secs in M_SETS[:2]:
            for s in range(10):
                segs = M.make_maze(nx, ny, cell, 1000 + s)[0]
                dn.reset()
                res.append(M.run(dn, segs, nx, ny, cell, secs, s))
                clocks += dn.clocks; steps += dn.steps
        ok = [r for r in res if r["ok"]]
        log(f"  {T:3d}  {clocks / steps:16.1f}  {clocks / steps / 448 * 100:7.1f}%  {len(ok):3d}/{len(res):<3d}  "
            f"{sum(r['crash'] for r in res):7d}  {np.mean([r['t'] for r in ok]):7.1f}s")
    log(f"\nwall time {time.time() - t0:.0f} s")


from eval_maze import SETS as M_SETS  # noqa: E402

if __name__ == "__main__":
    main()
