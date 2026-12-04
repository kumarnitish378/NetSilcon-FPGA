"""
NetSilcon-NF4x4 host tool (115200 8N1). Upload a network (wiring + weights) and test it.

  python nf_host.py --port COM5 info                      which model runs (C5)
  python nf_host.py --port COM5 test ../../models/skip/skip.json
        upload (C3), clear state (C7), run every golden vector (A5), PASS/FAIL
  python nf_host.py --port COM5 testall                    every model in models/, one after another
  python nf_host.py --port COM5 clear                      clear block states (C7)
Every run writes results/logs/hw_<command>_<time>.log and .csv.
needs: pip install pyserial numpy
"""
import argparse, csv, glob, json, os, sys, time, zlib
import serial

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
ap = argparse.ArgumentParser()
ap.add_argument("--port", required=True)
ap.add_argument("cmd", choices=["info", "test", "testall", "clear"])
ap.add_argument("model", nargs="?")
a = ap.parse_args()
os.makedirs(os.path.join(ROOT, "results", "logs"), exist_ok=True)
stamp = time.strftime("%Y%m%d_%H%M%S")
logf = open(os.path.join(ROOT, "results", "logs", f"hw_{a.cmd}_{stamp}.log"), "w")
cw = csv.writer(open(os.path.join(ROOT, "results", "logs", f"hw_{a.cmd}_{stamp}.csv"), "w", newline=""))
cw.writerow(["model", "crc32", "upload_status", "upload_s", "vectors", "mismatches", "latency_clocks_min", "latency_clocks_max", "seconds_per_inference"])
def log(s):
    print(s); logf.write(s + "\n"); logf.flush()

ser = serial.Serial(a.port, 115200, timeout=3)
time.sleep(0.2); ser.reset_input_buffer()


def read(n):
    r = ser.read(n)
    if len(r) != n: raise IOError(f"timeout: got {len(r)} of {n} bytes")
    return r


def info():
    ser.write(b"\xC5"); r = read(6)
    crc = int.from_bytes(r[1:5], "little")
    log(f"model running: CRC-32 {crc:08X}, source {'uploaded' if r[5] else 'built-in (motor_fault)'}")
    return crc


def test(path):
    m = json.load(open(path)); img = bytes.fromhex(m["image_hex"])
    t0 = time.time()
    ser.write(b"\xC3" + img + (zlib.crc32(img) & 0xFFFFFFFF).to_bytes(4, "little"))
    r = read(6); up_s = time.time() - t0
    st = r[1]; crc = int.from_bytes(r[2:6], "little")
    log(f"{m['name']}: upload status {st} ({['ok', 'CRC error', 'timeout'][st] if st < 3 else '?'}), "
        f"CRC-32 {crc:08X} (file {m['crc32']}), {up_s*1000:.0f} ms")
    if st != 0:
        cw.writerow([m["name"], m["crc32"], st, f"{up_s:.3f}", 0, "", "", "", ""]); return False
    ser.write(b"\xC7"); read(1)                         # start from a cleared state, like Python
    bad, lats, t1 = 0, [], time.time()
    for x, y in m["tests"]:
        ser.write(b"\xA5" + bytes(v & 0xFF for v in x)); r = read(19)
        got = [v - 256 if v > 127 else v for v in r[1:17]]
        lats.append(r[17] | r[18] << 8)
        if got != y:
            bad += 1
            if bad <= 3: log(f"  MISMATCH x={x}\n    board  {got}\n    python {y}")
    dt = (time.time() - t1) / len(m["tests"])
    log(f"{m['name']}: {len(m['tests'])} vectors, {bad} mismatches, latency {min(lats)}..{max(lats)} clocks "
        f"({min(lats)/27:.1f}..{max(lats)/27:.1f} us at 27 MHz), {dt*1000:.1f} ms per inference incl. UART")
    cw.writerow([m["name"], m["crc32"], st, f"{up_s:.3f}", len(m["tests"]), bad, min(lats), max(lats), f"{dt:.5f}"])
    return bad == 0


log(f"NetSilcon-NF4x4 host, port {a.port}")
if a.cmd == "info": info()
elif a.cmd == "clear": ser.write(b"\xC7"); log("clear: " + read(1).hex())
elif a.cmd == "test":
    ok = test(a.model); info(); log(f"RESULT {'PASS' if ok else 'FAIL'}")
else:
    paths = sorted(glob.glob(os.path.join(ROOT, "models", "*", "*.json")))
    res = [test(p) for p in paths]; info()
    log(f"RESULT hardware: {sum(res)}/{len(res)} networks bit-exact on one bitstream")
