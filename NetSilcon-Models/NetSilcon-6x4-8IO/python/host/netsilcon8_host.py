"""NetSilcon-6x4-8IO host: live inference and model upload over the Tang Nano 20K USB serial port.

    pip install pyserial
    python netsilcon8_host.py COM7 --info                       which model is the chip running?
    python netsilcon8_host.py COM7 --values 10 24 3500 60 1.5 30 3 2    one reading, 8 values in real units
    python netsilcon8_host.py COM7 --test                       all 576 golden vectors, bit-exact check
    python netsilcon8_host.py COM7 --demo                       demo scenarios of the running model
    python netsilcon8_host.py COM7 --load ../../models/greenhouse/greenhouse.json --corrupt   must be REFUSED
    python netsilcon8_host.py COM7 --load ../../models/greenhouse/greenhouse.json             new job
    Use the port name EMU instead of COM7 to talk to a Python emulator of the chip (no board needed).

Protocol (115200 8N1):
    A5 x0..x7                      -> 5A y0..y7 class latency        (11 bytes)
    C3 <273-byte image> CRC_hi lo  -> 3C status crc_lo crc_hi loads  (status 0 ok, 1 CRC error, 2 timeout)
    C5                             -> 5C crc_lo crc_hi source loads  (source 0 built-in, 1 uploaded)
Every run writes a .log and a .csv to results/logs/host/.
"""
import argparse
import csv
import glob
import json
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "python", "model"))
import nn8                                                   # noqa: E402

BUILTIN = "motor_diag"


def s8(v): return v - 256 if v > 127 else v


class Model:
    def __init__(self, path):
        d = json.load(open(path))
        self.__dict__.update(d)
        self.path = path
        self.Wq, self.bq = nn8.split(self.weights, self.biases)
        self.img = nn8.image(self.weights, self.biases, self.shifts)
        assert f"{nn8.crc16(self.img):04X}" == self.crc16, f"{path}: CRC in the file does not match its numbers"

    def ref(self, q):
        return nn8.int_forward(self.Wq, self.bq, self.shifts, [q])[0]

    def to_q(self, values):
        return [int(v) for v in nn8.to_q(values, [i["range"] for i in self.inputs])]

    def decide(self, y):
        if self.kind == "classifier":
            return self.outputs[int(np.argmax(y))]
        on = [lab for lab, v in zip(self.outputs, y) if v > 0]
        return " ".join(on) if on else "(all OFF)"


def all_models():
    return {m.name: m for m in (Model(p) for p in sorted(glob.glob(os.path.join(ROOT, "models", "*", "*.json"))))}


# --------------------------------------------------------------------------- the chip (real or emulated)
class Emulator:
    """Python model of the board protocol (same rules as fpga/board/tangnano20k_uart.v)."""
    def __init__(self):
        b = all_models()[BUILTIN]
        self.w, self.b, self.sh = list(b.weights), list(b.biases), list(b.shifts)
        self.crc, self.src, self.loads = 0, 0, 0
        self.out = b""

    def write(self, data):
        if data[0] == 0xA5:
            W, B = nn8.split(self.w, self.b)
            y = nn8.int_forward(W, B, self.sh, [list(data[1:9])])[0]
            self.out += bytes([0x5A] + [v & 255 for v in y] + [int(np.argmax(y)), 21])
        elif data[0] == 0xC3:
            img, c = data[1:274], data[274] << 8 | data[275]
            ok = len(data) == 276 and nn8.crc16(img) == c
            if ok:
                self.w = [s8(v) for v in img[:204]]
                self.b = [v - 65536 if v > 32767 else v for v in (img[204 + 2 * i] | img[205 + 2 * i] << 8 for i in range(32))]
                self.sh = list(img[268:273]); self.crc, self.src = c, 1; self.loads += 1
            cr = nn8.crc16(img)
            self.out += bytes([0x3C, 0 if ok else 1, cr & 255, cr >> 8, self.loads])
        elif data[0] == 0xC5:
            self.out += bytes([0x5C, self.crc & 255, self.crc >> 8, self.src, self.loads])

    def read(self, n):
        r, self.out = self.out[:n], self.out[n:]
        return r

    def reset_input_buffer(self): self.out = b""
    def close(self): pass


class Chip:
    def __init__(self, port):
        if port.upper() == "EMU":
            self.s = Emulator(); self.emulated = True
        else:
            import serial
            self.s = serial.Serial(port, 115200, timeout=0.5); self.emulated = False
            time.sleep(0.05); self.s.reset_input_buffer()

    def xfer(self, tx, n, header, timeout=0.5):
        self.s.reset_input_buffer()
        t0 = time.perf_counter()
        self.s.write(bytes(tx))
        rx = b""
        while len(rx) < n and time.perf_counter() - t0 < timeout:
            rx += self.s.read(n - len(rx))
        rtt = (time.perf_counter() - t0) * 1000
        if len(rx) != n or rx[0] != header:
            raise IOError(f"bad reply {rx.hex(' ')} (expected {n} bytes starting {header:02X})")
        return rx, rtt

    def infer(self, q):
        rx, rtt = self.xfer([0xA5] + list(q), 11, 0x5A)
        return [s8(v) for v in rx[1:9]], rx[9], rx[10], rtt

    def info(self):
        rx, _ = self.xfer([0xC5], 5, 0x5C)
        return rx[1] | rx[2] << 8, rx[3], rx[4]

    def load(self, model, corrupt=False):
        c = nn8.crc16(model.img) ^ (1 if corrupt else 0)
        rx, rtt = self.xfer([0xC3] + list(model.img) + [c >> 8, c & 255], 5, 0x3C, timeout=1.5)
        return rx[1], rx[2] | rx[3] << 8, rx[4], rtt


# --------------------------------------------------------------------------- logging
class Log:
    def __init__(self, mode, port):
        d = os.path.join(ROOT, "results", "logs", "host")
        os.makedirs(d, exist_ok=True)
        stem = os.path.join(d, f"{time.strftime('%Y%m%d_%H%M%S')}_{mode}{'_emu' if port.upper() == 'EMU' else ''}")
        self.f = open(stem + ".log", "w")
        self.c = csv.writer(open(stem + ".csv", "w", newline=""))
        self.c.writerow(["model", "x0..x7 (q)", "y0..y7 chip", "y0..y7 python", "class", "decision", "match", "latency_clk", "rtt_ms"])
        self.stem = stem
        self(f"NetSilcon-6x4-8IO host, {mode} on {port}, {time.strftime('%Y-%m-%d %H:%M:%S')}")

    def __call__(self, s=""):
        print(s); self.f.write(s + "\n"); self.f.flush()

    def row(self, m, q, y, ref, cls, lat, rtt):
        self.c.writerow([m.name, " ".join(map(str, q)), " ".join(map(str, y)), " ".join(map(str, ref)),
                         cls, m.decide(y), int(list(y) == list(ref)), lat, f"{rtt:.2f}"])


def running(chip, models):
    crc, src, loads = chip.info()
    if src == 0:
        return models[BUILTIN], f"built-in model ({BUILTIN}), uploads since power-up: {loads}"
    for m in models.values():
        if int(m.crc16, 16) == crc:
            return m, f"uploaded model {m.name} (CRC {crc:04X}), uploads since power-up: {loads}"
    raise SystemExit(f"chip runs an uploaded model with CRC {crc:04X} that is not in models/")


def show(chip, log, m, values):
    q = m.to_q(values)
    y, cls, lat, rtt = chip.infer(q)
    ref = list(m.ref(q))
    log.row(m, q, y, ref, cls, lat, rtt)
    ok = "bit-exact" if list(y) == ref else f"MISMATCH (python {ref})"
    log(f"  {' '.join(f'{v:g}' for v in values):38s} -> y {' '.join(f'{v:4d}' for v in y)} | class {cls} "
        f"| {m.decide(y):28s} | {lat} clk, {ok}")
    return list(y) == ref


def main():
    ap = argparse.ArgumentParser(description="NetSilcon-6x4-8IO live inference + model update host")
    ap.add_argument("port", help="serial port (COM7, /dev/ttyUSB1) or EMU for the Python emulator")
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--info", action="store_true")
    g.add_argument("--values", nargs=8, type=float, metavar="X")
    g.add_argument("--test", action="store_true")
    g.add_argument("--demo", action="store_true")
    g.add_argument("--load", metavar="MODEL.json")
    ap.add_argument("--corrupt", action="store_true", help="with --load: send a wrong CRC on purpose")
    a = ap.parse_args()
    mode = next(k for k in ("info", "values", "test", "demo", "load") if getattr(a, k))
    chip, models, log = Chip(a.port), all_models(), Log(mode + ("_corrupt" if a.corrupt else ""), a.port)
    if chip.emulated:
        log("(EMULATOR: answers come from Python, not from the FPGA)")

    if a.load:
        m = Model(a.load)
        status, crc, loads, rtt = chip.load(m, corrupt=a.corrupt)
        text = {0: "LOADED", 1: "REFUSED: CRC error, old model kept", 2: "REFUSED: timeout, old model kept"}[status]
        log(f"Upload {m.name} ({len(m.img)} bytes + CRC{' corrupted on purpose' if a.corrupt else ''}): {text}, "
            f"CRC {crc:04X}, loads {loads}, round trip {rtt:.0f} ms")
    m, desc = running(chip, models)
    log(f"Running: {desc}")
    if a.values:
        show(chip, log, m, a.values)
    elif a.demo:
        for d in m.demo:
            log(f"\n{d['title']}")
            log(f"  inputs: {' '.join(i['name'] for i in m.inputs)}")
            for r in d["rows"]:
                show(chip, log, m, r)
    elif a.test:
        bad, lats, rtts = 0, [], []
        for t in m.tests:
            y, cls, lat, rtt = chip.infer(t[:8])
            ok = list(y) == list(t[8:16]) and cls == int(np.argmax(t[8:16]))
            bad += not ok; lats.append(lat); rtts.append(rtt)
            log.row(m, t[:8], y, t[8:16], cls, lat, rtt)
        log(f"Golden vectors: {len(m.tests)}, mismatches {bad}, latency {min(lats)}..{max(lats)} clocks, "
            f"round trip median {np.median(rtts):.2f} ms")
        log("RESULT: " + ("PASS - chip matches the Python int8 model bit for bit" if bad == 0 else "FAIL"))
    log(f"Log: {os.path.relpath(log.stem, ROOT)}.log / .csv")


if __name__ == "__main__":
    main()
