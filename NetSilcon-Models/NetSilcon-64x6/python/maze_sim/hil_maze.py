"""Hardware-in-the-loop maze test: the REAL FPGA (NetSilcon-64x6, maze model) drives the simulated
rover through test mazes it has never seen. Every chip answer is checked against the Python int8
model, and each maze is also driven by the Python model: bit-exact hardware must give the same
trajectory, so the same result and the same time.

    python hil_maze.py COM7                 # 2 sets x 5 mazes (4x4 and 6x6 cells, 1.6 m corridors)
    python hil_maze.py COM7 -n 10 --sets 0,1,3

Writes results/logs/<date_time>_hilmaze.log and .csv (one row per chip decision).
"""
import argparse
import datetime
import os
import sys
import time

import numpy as np

from maze_sim import make_maze, run, r6, MazeNet, MAZE_MODEL, ROOT
from eval_maze import SETS


class Tee:
    def __init__(self, path):
        self.f = open(path, "w", encoding="utf-8")

    def __call__(self, s=""):
        print(s, flush=True)
        self.f.write(s + "\n"); self.f.flush()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("-n", type=int, default=5, help="mazes per set")
    ap.add_argument("--sets", default="0,1", help="which sets of eval_maze.SETS (0: 4x4, 1: 6x6, 2: 8x8, 3: 6x6 narrow)")
    a = ap.parse_args()
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    logs = os.path.join(ROOT, "results", "logs")
    os.makedirs(logs, exist_ok=True)
    log = Tee(os.path.join(logs, f"{stamp}_hilmaze.log"))
    chip = r6.HilChip64(a.port, path=MAZE_MODEL, log_path=os.path.join(logs, f"{stamp}_hilmaze.csv"))
    ref = MazeNet()
    log(f"NetSilcon-64x6 maze hardware-in-the-loop test {stamp}")
    log(f"chip model {chip.name}  CRC-32 {chip.crc:08X}  port {a.port}")
    log("test mazes: seeds 1000+ (never used in training); the Python int8 model drives the same mazes for comparison")
    tot = dict(n=0, hw=0, py=0, same=0, crash=0)
    t_all = time.time()
    for si in map(int, a.sets.split(",")):
        nx, ny, cell, secs = SETS[si]
        log(f"set {si}: maze {nx}x{ny} cells, {cell} m corridors, limit {secs} s")
        for s in range(a.n):
            segs = make_maze(nx, ny, cell, 1000 + s)[0]
            t0, k0 = time.time(), chip.steps
            hw = run(chip, segs, nx, ny, cell, secs, s)
            py = run(ref, segs, nx, ny, cell, secs, s)
            same = hw["result"] == py["result"] and abs(hw["t"] - py["t"]) < 1e-9
            tot["n"] += 1; tot["hw"] += hw["ok"]; tot["py"] += py["ok"]; tot["same"] += same; tot["crash"] += hw["crash"]
            log(f"  maze seed {1000 + s}: FPGA {hw['result']:7s} {hw['t']:6.1f} s   Python {py['result']:7s} {py['t']:6.1f} s   "
                f"{'identical' if same else 'DIFFERENT'}   chip decisions {chip.steps - k0}   mismatches so far {chip.mismatch}   "
                f"({time.time() - t0:.0f} s wall)")
    log("")
    log(f"mazes: {tot['n']}   solved by the FPGA: {tot['hw']}   by the Python model: {tot['py']}   "
        f"identical runs: {tot['same']}/{tot['n']}   crashes: {tot['crash']}")
    log(chip.summary())
    log(f"wall time {time.time() - t_all:.0f} s")
    ok = chip.mismatch == 0 and tot["same"] == tot["n"]
    log(f"RESULT: {'PASS' if ok else 'FAIL'}")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
