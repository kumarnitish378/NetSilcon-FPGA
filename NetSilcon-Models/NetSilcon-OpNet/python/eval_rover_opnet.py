"""
Closed-loop test of the rover equation against the NetSilcon-64x6 rover network (22,928
parameters) and the teacher rules, with the 64x6 test protocol (same simulator, worlds, starts,
supervisor, safety stop). Writes results/results_rover_opnet.txt.

Standard test: 4 worlds x 20 starts x 120 s = 80 drives.  Unseen test: 40 random worlds (seeds
900000+, never used in training), 1 start, 120 s. Both with the supervisor and the safety stop on,
plus the standard test without the supervisor.
"""
import json
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import opnet as O  # noqa: E402
import rover_data as RD  # noqa: E402
from train_rover_opnet import EqChip  # noqa: E402

r6 = RD.r6
ROOT = os.path.join(HERE, "..")
lines = []


def say(s=""):
    print(s, flush=True)
    lines.append(s)


def main():
    d = json.load(open(os.path.join(ROOT, "models", "rover", "rover_opnet.json")))
    eq = O.Equation.from_json(d)
    bad = int((eq.forward_int(np.array([t["x"] for t in d["test_vectors"]])) != np.array([t["y"] for t in d["test_vectors"]])).any(1).sum())
    assert bad == 0, "equation does not match its golden vectors"
    chips = [("teacher rules (reference)", r6.TeacherChip()),
             ("64x6 network, 22,928 parameters", r6.Chip64()),
             (f"learned equation, {len(eq.nodes)} nodes", EqChip(eq))]
    unseen = [f"rand{900000 + i}" for i in range(40)]
    say(f"Rover equation test {time.strftime('%Y-%m-%d')}: {len(eq.nodes)} nodes {eq.op_counts()}, "
        f"int8-input integer maths (bit-exact with the Verilog)")
    say(f"{'driver / test':52s} {'crashes':>7s} {'stuck':>7s} {'avg m':>7s}")
    for test, kw in [("4 worlds x 20 starts, supervisor ON", dict(worlds=r6.rs.WORLDS, runs=20, unstick=True)),
                     ("40 unseen worlds, supervisor ON", dict(worlds=unseen, runs=1, unstick=True)),
                     ("4 worlds x 20 starts, supervisor OFF", dict(worlds=r6.rs.WORLDS, runs=20, unstick=False))]:
        say(f"\n{test}")
        for name, chip in chips:
            t = time.time()
            _, tot = r6.batch(chip, kw["worlds"], kw["runs"], 120, unstick=kw["unstick"], quiet=True)
            say(f"  {name:50s} {tot['crashed']:3d}/{tot['drives']:<3d} {tot['stuck']:3d}/{tot['drives']:<3d} "
                f"{tot['avg_m']:7.1f}   ({time.time() - t:.0f} s)")
    with open(os.path.join(ROOT, "results", "results_rover_opnet.txt"), "w") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
