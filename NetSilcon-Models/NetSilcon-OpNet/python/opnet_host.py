"""PC side of NetSilcon-OpNet on the Tang Nano 20K (protocol in python/make_board.py).

    python opnet_host.py COM7 info                     what is on the chip
    python opnet_host.py COM7 test                     golden vectors + 2,000 random vectors per equation
    python opnet_host.py COM7 drive [--missions 6]     the board drives the simulated rover (waypoints);
                                                       every answer checked against the Python integer model
    python opnet_host.py COM7 all

Every run writes results/logs/<date_time>_<command>.log.
"""
import argparse
import datetime
import json
import os
import platform
import sys
import time

import numpy as np
import serial

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import opnet as O  # noqa: E402

# the board build holds the short-constant (k2) equations: every scale is at most 2 powers of two
MODELS = [os.path.join(ROOT, "models", "drive", "drive_opnet_k2.json"),
          os.path.join(ROOT, "models", "rover", "rover_opnet_k2.json")]
LOGS = os.path.join(ROOT, "results", "logs")


class Log:
    def __init__(self, name):
        os.makedirs(LOGS, exist_ok=True)
        self.base = os.path.join(LOGS, datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + "_" + name)
        self.f = open(self.base + ".log", "w", encoding="utf-8")
        self(f"NetSilcon-OpNet host  {datetime.datetime.now().isoformat(timespec='seconds')}  "
             f"Python {platform.python_version()}  {platform.platform()}")
        self(f"command: {' '.join(sys.argv[1:])}")

    def __call__(self, s=""):
        print(s, flush=True)
        self.f.write(s + "\n")
        self.f.flush()


class Chip:
    def __init__(self, port):
        # timeout set ONCE (changing it makes the BL616 USB bridge re-initialise its UART)
        self.sp = serial.Serial(port, 115200, timeout=0.1, write_timeout=2.0)
        time.sleep(0.2)
        self.sp.reset_input_buffer()
        self.link_errors = 0

    def _read(self, n, t_max=1.0):
        buf, t0 = b"", time.time()
        while len(buf) < n and time.time() - t0 < t_max:
            buf += self.sp.read(n - len(buf))
        if len(buf) < n:
            raise IOError(f"timeout: got {len(buf)} of {n} bytes")
        return buf

    def info(self):
        self.sp.write(bytes([0xE5]))
        r = self._read(2)
        n = r[1]
        rest = self._read(4 * n + 1)
        body = bytes([n]) + rest[:-1]
        if r[0] != 0xE6 or sum(body) & 0xFF != rest[-1]:
            raise IOError(f"bad info reply {(r + rest).hex()}")
        return [dict(n_in=rest[4 * k], n_out=rest[4 * k + 1], nodes=rest[4 * k + 2] | rest[4 * k + 3] << 8) for k in range(n)]

    def run(self, sel, q):
        x = [int(v) & 0xFF for v in q] + [0] * (16 - len(q))
        body = bytes([sel] + x)
        frame = bytes([0xE1]) + body + bytes([sum(body) & 0xFF])
        for attempt in range(3):
            t0 = time.perf_counter()
            self.sp.write(frame)
            try:
                r = self._read(5)
            except IOError:
                self.link_errors += 1
                self.sp.reset_input_buffer()
                continue
            ms = (time.perf_counter() - t0) * 1000
            if r[0] == 0xE2 and r[1] == sel and (r[1] + r[2] + r[3]) & 0xFF == r[4]:
                y = [v - 256 if v > 127 else v for v in r[2:4]]
                return y, ms
            self.link_errors += 1
            self.sp.reset_input_buffer()
        raise IOError("no valid reply after 3 attempts")


def load_models():
    out = []
    for p in MODELS:
        if os.path.exists(p):
            d = json.load(open(p))
            out.append((d, O.Equation.from_json(d)))
    return out


def cmd_info(chip, log, models):
    inf = chip.info()
    ok = len(inf) == len(models)
    for k, (i, (d, eq)) in enumerate(zip(inf, models)):
        same = (i["n_in"], i["n_out"], i["nodes"]) == (eq.n_in, len(eq.outs), len(eq.nodes))
        ok &= same
        log(f"equation {k}: {d['name']}  inputs {i['n_in']}  outputs {i['n_out']}  nodes {i['nodes']}  "
            f"{'matches' if same else 'DIFFERS FROM'} the model file")
    log(f"RESULT: {'PASS' if ok else 'FAIL'}")
    return ok


def cmd_test(chip, log, models, n_random=2000):
    ok = True
    for k, (d, eq) in enumerate(models):
        X = np.array([t["x"] for t in d["test_vectors"]])
        Y = np.array([t["y"] for t in d["test_vectors"]])
        lo = -127 if X.min() < 0 else 0
        Xr = np.random.default_rng(7).integers(lo, 128, (n_random, eq.n_in))
        X, Y = np.vstack([X, Xr]), np.vstack([Y, eq.forward_int(Xr)])
        bad, rts = 0, []
        for x, y in zip(X, Y):
            got, ms = chip.run(k, x)
            rts.append(ms)
            if got != list(y):
                bad += 1
                if bad <= 5:
                    log(f"  mismatch: x {list(x)} chip {got} python {list(y)}")
        ok &= bad == 0
        log(f"{d['name']}: {len(X)} vectors ({len(d['test_vectors'])} golden + {n_random} random), {bad} mismatches, "
            f"round trip avg {np.mean(rts):.1f} ms")
    log(f"link retries: {chip.link_errors}")
    log(f"RESULT: {'PASS' if ok else 'FAIL'}")
    return ok


def cmd_drive(chip, log, models, missions):
    import rover_drive as R
    import train_drive as TD
    k = next(i for i, (d, _) in enumerate(models) if d["name"] == "drive_opnet")
    eq = models[k][1]
    st = dict(n=0, bad=0)

    def chip_policy(meas):
        q = R.to_q(meas)
        y, _ = chip.run(k, q)
        st["n"] += 1
        st["bad"] += y != list(eq.forward_int(q[None])[0])
        return y[0] / 127.0, y[1] / 127.0
    ok = True
    for i in range(missions):
        kind = ["square", "zigzag"][i] if i < 2 else "random"
        a = R.run(chip_policy, np.random.default_rng(960000 + i), kind=kind, noise=1.0)
        b = R.run(TD.EqPolicy(eq), np.random.default_rng(960000 + i), kind=kind, noise=1.0)
        same = all(a[f] == b[f] for f in ("done", "time", "ct_mean", "ct_max", "speed_err"))
        ok &= same and a["done"]
        log(f"mission {i} ({kind}): board {'done' if a['done'] else 'NOT done'} in {a['time']:.1f} s, cross-track mean "
            f"{a['ct_mean']:.3f} m, max {a['ct_max']:.2f} m | Python identical: {'yes' if same else 'NO'}")
    log(f"board answers: {st['n']}, mismatches vs Python: {st['bad']}, link retries: {chip.link_errors}")
    ok &= st["bad"] == 0
    log(f"RESULT: {'PASS' if ok else 'FAIL'}")
    return ok


def cmd_lidar(chip, log, models, runs=1, seconds=60):
    """the board drives the LiDAR rover (64x6 simulator, supervisor + safety stop on the PC)"""
    import rover_data as RD
    from train_rover_opnet import EqChip
    r6 = RD.r6
    k = next(i for i, (d, _) in enumerate(models) if d["name"] == "rover_opnet")
    eq = models[k][1]
    st = dict(n=0, bad=0)

    class BoardChip:
        name, crc = "rover equation on the board", 0

        def run(self, q):
            y, _ = chip.run(k, q)
            st["n"] += 1
            st["bad"] += y != list(eq.forward_int(np.array([q]))[0])
            return [int(y[0]), int(y[1])] + [0] * 14
    ok = True
    for w in r6.rs.WORLDS:
        for s0 in range(runs):
            a = r6.drive(BoardChip(), w, seconds, seed=s0, unstick=True)
            b = r6.drive(EqChip(eq), w, seconds, seed=s0, unstick=True)
            same = a == b
            ok &= same and not a["crashed"]
            log(f"{w} start {s0}: board crashed {a['crashed']}, stuck {a['stuck']}, {a['metres']:.1f} m in {a['seconds']:.0f} s | "
                f"Python identical: {'yes' if same else 'NO'}")
    log(f"board answers: {st['n']}, mismatches vs Python: {st['bad']}, link retries: {chip.link_errors}")
    ok &= st["bad"] == 0
    log(f"RESULT: {'PASS' if ok else 'FAIL'}")
    return ok


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("cmd", choices=["info", "test", "drive", "lidar", "all"])
    ap.add_argument("--missions", type=int, default=6)
    a = ap.parse_args()
    log = Log(a.cmd)
    chip = Chip(a.port)
    models = load_models()
    models = models[:len(chip.info())]          # a bitstream may hold only the first equations (drive first)
    ok = True
    if a.cmd in ("info", "all"):
        ok &= cmd_info(chip, log, models)
    if a.cmd in ("test", "all"):
        ok &= cmd_test(chip, log, models)
    if a.cmd in ("drive", "all"):
        ok &= cmd_drive(chip, log, models, a.missions)
    if a.cmd in ("lidar", "all") and any(d["name"] == "rover_opnet" for d, _ in models):
        ok &= cmd_lidar(chip, log, models)
    log(f"ALL: {'PASS' if ok else 'FAIL'}")
    sys.exit(0 if ok else 1)
