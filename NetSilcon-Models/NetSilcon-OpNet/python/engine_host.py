"""PC side of the loadable equation engine on the Tang Nano 20K (protocol: fpga/engine/tangnano20k_opengine.v).

    python engine_host.py COM7 info
    python engine_host.py COM7 load 0 ../models/drive/drive_opnet_k2.json     upload a program into slot 0
    python engine_host.py COM7 all      the full board test:
        upload drive -> slot 0, rover -> slot 1; refuse a damaged upload; 3,000 vectors per program;
        6 waypoint missions (slot 0) and 4 LiDAR drives (slot 1) with the board in the loop;
        reload slot 0 with the rover program and run its vectors there
Every run writes results/logs/<date_time>_engine_<command>.log.
"""
import argparse
import json
import os
import sys
import time

import numpy as np
import serial

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import engine_compile as EC  # noqa: E402
import opnet as O  # noqa: E402
from opnet_host import Log  # noqa: E402

DRIVE = os.path.join(ROOT, "models", "drive", "drive_opnet_k2.json")
ROVER = os.path.join(ROOT, "models", "rover", "rover_opnet_k2.json")


class Refused(Exception):
    """the engine answered E3: empty slot or bad checksum"""


class Engine:
    def __init__(self, port):
        self.sp = serial.Serial(port, 115200, timeout=0.1, write_timeout=2.0)   # timeout set once (BL616 bridge)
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
        r = self._read(30)
        if r[0] != 0xE6 or sum(r[1:29]) & 0xFF != r[29]:
            raise IOError(f"bad info reply {r.hex()}")
        return [dict(valid=bool(r[1 + 7 * k]), n=r[2 + 7 * k] | r[3 + 7 * k] << 8,
                     crc=int.from_bytes(r[4 + 7 * k:8 + 7 * k], "little")) for k in range(4)]

    def load(self, slot, data, crc=None):
        n = len(data) // 12
        c = EC.crc32(data) if crc is None else crc
        t0 = time.time()
        self.sp.write(bytes([0xEA, slot, n & 0xFF, n >> 8]) + data + c.to_bytes(4, "little"))
        r = self._read(8, 3.0)
        if r[0] != 0xEB or sum(r[1:7]) & 0xFF != r[7]:
            raise IOError(f"bad upload reply {r.hex()}")
        return r[2], int.from_bytes(r[3:7], "little"), time.time() - t0

    def run(self, slot, q):
        x = [int(v) & 0xFF for v in q] + [0] * (16 - len(q))
        body = bytes([slot] + x)
        frame = bytes([0xE1]) + body + bytes([sum(body) & 0xFF])
        for _ in range(3):
            t0 = time.perf_counter()
            self.sp.write(frame)
            try:
                r = self._read(1)
                if r[0] == 0xE3:
                    raise Refused("run refused (empty slot or bad checksum)")
                r += self._read(8)
            except IOError:
                self.link_errors += 1; self.sp.reset_input_buffer(); continue
            if r[0] == 0xE2 and r[1] == slot and sum(r[1:8]) & 0xFF == r[8]:
                y = [v - 256 if v > 127 else v for v in r[2:6]]
                return y, r[6] | r[7] << 8, (time.perf_counter() - t0) * 1000
            self.link_errors += 1; self.sp.reset_input_buffer()
        raise IOError("no valid reply after 3 attempts")


def program(path):
    d = json.load(open(path))
    eq = O.Equation.from_json(d)
    words = EC.encode(EC.compile_eq(eq))
    return d, eq, words, EC.to_bytes(words)


def test_vectors(eng, log, slot, d, eq, n_random=2000):
    X = np.array([t["x"] for t in d["test_vectors"]])
    lo = -127 if X.min() < 0 else 0
    X = np.vstack([X, np.random.default_rng(7).integers(lo, 128, (n_random, eq.n_in))])
    ref = eq.forward_int(X)
    bad, cyc, rts = 0, set(), []
    for x, y in zip(X, ref):
        got, c, ms = eng.run(slot, x)
        cyc.add(c); rts.append(ms)
        if got[:len(y)] != list(y):
            bad += 1
            if bad <= 5:
                log(f"  mismatch: x {list(x)} board {got[:len(y)]} python {list(y)}")
    log(f"{d['name']} in slot {slot}: {len(X)} vectors ({len(d['test_vectors'])} golden + {n_random} random), {bad} mismatches; "
        f"engine clocks per run {sorted(cyc)} = {max(cyc) / 27:.1f} us at 27 MHz; USB round trip avg {np.mean(rts):.1f} ms")
    return bad == 0


def drive_missions(eng, log, slot, eq, missions=6):
    import rover_drive as R
    import train_drive as TD
    st = dict(n=0, bad=0)

    def pol(meas):
        q = R.to_q(meas)
        y, _, _ = eng.run(slot, q)
        st["n"] += 1; st["bad"] += y[:2] != list(eq.forward_int(q[None])[0])
        return y[0] / 127.0, y[1] / 127.0
    ok = True
    for i in range(missions):
        kind = ["square", "zigzag"][i] if i < 2 else "random"
        a = R.run(pol, np.random.default_rng(960000 + i), kind=kind, noise=1.0)
        b = R.run(TD.EqPolicy(eq), np.random.default_rng(960000 + i), kind=kind, noise=1.0)
        same = all(a[f] == b[f] for f in ("done", "time", "ct_mean", "ct_max", "speed_err"))
        ok &= same and a["done"]
        log(f"  mission {i} ({kind}): board {'done' if a['done'] else 'NOT done'} in {a['time']:.1f} s, cross-track mean "
            f"{a['ct_mean']:.3f} m | Python identical: {'yes' if same else 'NO'}")
    log(f"  waypoint driving: {st['n']} board decisions, {st['bad']} mismatches")
    return ok and st["bad"] == 0


def lidar_drives(eng, log, slot, eq, seconds=60):
    import rover_data as RD
    from train_rover_opnet import EqChip
    r6 = RD.r6
    st = dict(n=0, bad=0)

    class BoardChip:
        name, crc = "rover equation on the engine", 0

        def run(self, q):
            y, _, _ = eng.run(slot, q)
            st["n"] += 1; st["bad"] += y[:2] != list(eq.forward_int(np.array([q]))[0])
            return [int(y[0]), int(y[1])] + [0] * 14
    ok = True
    for w in r6.rs.WORLDS:
        a = r6.drive(BoardChip(), w, seconds, seed=0, unstick=True)
        b = r6.drive(EqChip(eq), w, seconds, seed=0, unstick=True)
        ok &= a == b and not a["crashed"]
        log(f"  {w}: board crashed {a['crashed']}, {a['metres']:.1f} m in {a['seconds']:.0f} s | Python identical: {'yes' if a == b else 'NO'}")
    log(f"  LiDAR driving: {st['n']} board decisions, {st['bad']} mismatches")
    return ok and st["bad"] == 0


def cmd_all(eng, log):
    dd, deq, dw, db = program(DRIVE)
    rd, req, rw, rb = program(ROVER)
    ok = True
    for slot, (d, data) in enumerate([(dd, db), (rd, rb)]):
        st, crc, dt = eng.load(slot, data)
        good = st == 0 and crc == EC.crc32(data)
        ok &= good
        log(f"upload {d['name']} -> slot {slot}: status {st}, CRC-32 {crc:08X}, {len(data)} bytes in {dt:.2f} s: {'OK' if good else 'FAIL'}")
    bad = bytearray(db); bad[100] ^= 0x10
    st, crc, _ = eng.load(2, bytes(bad), crc=EC.crc32(db))
    try:
        eng.run(2, [0] * 16); refused = False
    except Refused:
        refused = True
    ok &= st == 1 and refused
    log(f"damaged upload -> slot 2: status {st} (1 = CRC mismatch), run on slot 2 refused: {refused}")
    inf = eng.info()
    log("info: " + "; ".join(f"slot {k} {'valid' if s['valid'] else 'empty'} n={s['n']} CRC {s['crc']:08X}" for k, s in enumerate(inf)))
    ok &= test_vectors(eng, log, 0, dd, deq)
    ok &= test_vectors(eng, log, 1, rd, req)
    log("board drives the waypoint rover (slot 0):")
    ok &= drive_missions(eng, log, 0, deq)
    log("board drives the LiDAR rover (slot 1):")
    ok &= lidar_drives(eng, log, 1, req)
    st, crc, _ = eng.load(0, rb)
    log(f"reload: rover program -> slot 0, status {st}")
    ok &= st == 0 and test_vectors(eng, log, 0, rd, req, n_random=500)
    log(f"link retries: {eng.link_errors}")
    return ok


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("cmd", choices=["info", "load", "all"])
    ap.add_argument("args", nargs="*")
    a = ap.parse_args()
    log = Log(f"engine_{a.cmd}")
    eng = Engine(a.port)
    if a.cmd == "info":
        for k, s in enumerate(eng.info()):
            log(f"slot {k}: {'valid' if s['valid'] else 'empty'}, {s['n']} instructions, CRC-32 {s['crc']:08X}")
        sys.exit(0)
    if a.cmd == "load":
        d, eq, w, data = program(a.args[1])
        st, crc, dt = eng.load(int(a.args[0]), data)
        log(f"{d['name']} -> slot {a.args[0]}: status {st}, CRC-32 {crc:08X}, {dt:.2f} s")
        sys.exit(0 if st == 0 else 1)
    ok = cmd_all(eng, log)
    log(f"RESULT: {'PASS' if ok else 'FAIL'}")
    sys.exit(0 if ok else 1)
