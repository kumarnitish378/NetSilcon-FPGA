"""Board test for the logic gate networks: all 4 Exp-01 circuits on the Tang Nano 20K, over UART.

    python lgn_host.py COM7            # every golden vector of every circuit (4 x 4096)

Protocol (fpga/board/tangnano20k_lgn.v): A5 sel fl fr rl rr -> 5A sel {speed, steer}; A6 -> 5A FF 04.
Requests are sent in batches so the USB latency is paid once per batch, not once per vector.
Writes results/logs/<date_time>_board_lgn.log and .csv.
"""
import argparse
import datetime
import os
import platform
import sys
import time

import serial

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
MODELS = ["exp01_w180", "exp01_w360", "exp01_w720", "exp01_w1440"]


def golden(name):
    rows = []
    for line in open(os.path.join(ROOT, "fpga", name, "golden.hex")):
        v = int(line.strip(), 16)
        rows.append(([(v >> s) & 0xFF for s in (32, 24, 16, 8)], (v >> 4) & 3, v & 7))
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("--batch", type=int, default=32)
    a = ap.parse_args()
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    logs = os.path.join(ROOT, "results", "logs"); os.makedirs(logs, exist_ok=True)
    lf = open(os.path.join(logs, f"{stamp}_board_lgn.log"), "w", encoding="utf-8")
    cf = open(os.path.join(logs, f"{stamp}_board_lgn.csv"), "w", encoding="utf-8")
    cf.write("circuit,index,fl,fr,rl,rr,chip_speed,chip_steer,python_speed,python_steer,match\n")

    def log(s=""):
        print(s, flush=True); lf.write(s + "\n"); lf.flush()

    log(f"NetSilcon-6x4-LGNs board test {stamp}  port {a.port}  Python {platform.python_version()}  {platform.platform()}")
    sp = serial.Serial(a.port, 115200, timeout=2)
    time.sleep(0.2); sp.reset_input_buffer()
    sp.write(b"\xA6"); r = sp.read(3)
    log(f"info reply: {r.hex(' ')}  ({'4 circuits' if r == bytes([0x5A, 0xFF, 0x04]) else 'UNEXPECTED'})")
    if r != bytes([0x5A, 0xFF, 0x04]):
        log("RESULT: FAIL (no LGN bitstream answering)"); sys.exit(1)
    total_bad = total = 0
    for sel, name in enumerate(MODELS):
        g = golden(name); bad = 0; t0 = time.time()
        for i in range(0, len(g), a.batch):
            chunk = g[i:i + a.batch]
            sp.write(b"".join(bytes([0xA5, sel] + x) for x, _, _ in chunk))
            rep = sp.read(3 * len(chunk))
            if len(rep) != 3 * len(chunk):
                log(f"  {name}: short reply at vector {i} ({len(rep)} of {3 * len(chunk)} bytes)"); bad += len(chunk); continue
            for j, (x, ps, pt) in enumerate(chunk):
                h, s, o = rep[3 * j:3 * j + 3]
                cs, ct = (o >> 3) & 3, o & 7
                ok = h == 0x5A and s == sel and cs == ps and ct == pt
                bad += not ok
                cf.write(f"{name},{i + j},{x[0]},{x[1]},{x[2]},{x[3]},{cs},{ct},{ps},{pt},{int(ok)}\n")
                if not ok and bad <= 5:
                    log(f"  MISMATCH {name} #{i + j}: x={x} chip {h:02X} {s:02X} speed {cs} steer {ct}  python speed {ps} steer {pt}")
        dt = time.time() - t0
        log(f"{name}: {len(g)} golden vectors, {bad} mismatches  ({dt:.1f} s)")
        total += len(g); total_bad += bad
    log(f"all circuits: {total} vectors, {total_bad} mismatches")
    log(f"RESULT: {'PASS' if total_bad == 0 else 'FAIL'}")
    sys.exit(0 if total_bad == 0 else 1)


if __name__ == "__main__":
    main()
