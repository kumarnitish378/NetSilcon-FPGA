"""SDRAM step 1 board test: fill the Tang Nano 20K's built-in 8 MB SDRAM with an address
pattern and read it all back, several patterns, over the USB serial port.
    python sdram_host.py COM7
Log: ../results/logs/<date_time>_sdram_board.log"""
import datetime, os, platform, struct, sys, time
import serial

HERE = os.path.dirname(os.path.abspath(__file__))
SEEDS = [0x00000000, 0xFFFFFFFF, 0xA5A5A5A5, 0x5A5A5A5A, 0x12345678]
FULL = 262144                      # 32-byte bursts = 8 MB


def main():
    port = sys.argv[1] if len(sys.argv) > 1 else "COM7"
    os.makedirs(os.path.join(HERE, "..", "results", "logs"), exist_ok=True)
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    logf = open(os.path.join(HERE, "..", "results", "logs", f"{stamp}_sdram_board.log"), "w")
    def log(s):
        print(s, flush=True); logf.write(s + "\n"); logf.flush()
    log(f"NetSilcon-RV96 SDRAM step 1  {datetime.datetime.now().isoformat(timespec='seconds')}  "
        f"Python {platform.python_version()}  {platform.platform()}")
    s = serial.Serial(port, 115200, timeout=0.1, write_timeout=5.0)
    time.sleep(0.2); s.reset_input_buffer()

    def read(n, secs=5.0):
        out, t0 = bytearray(), time.time()
        while len(out) < n and time.time() - t0 < secs:
            out += s.read(n - len(out))
        return bytes(out)

    s.write(b"Q"); g = read(7)
    ok_q = len(g) == 7 and g[0] == ord("q") and g[6] == sum(g[1:6]) & 0xFF
    log(f"info: SDRAM ready {g[1] if ok_q else '?'}, refreshes so far {struct.unpack('<I', g[2:6])[0] if ok_q else '?'}"
        f"  ({'ok' if ok_q else 'BAD REPLY ' + g.hex()})")
    fails = 0 if ok_q and g[1] == 1 else 1
    total_err = 0

    def run(seed, n):
        s.write(b"T" + struct.pack("<I", seed) + struct.pack("<I", n)[:3])
        g = read(30, secs=20)
        if len(g) != 30 or g[0] != ord("T") or g[29] != sum(g[1:29]) & 0xFF:
            return None
        return struct.unpack("<7I", g[1:29])

    r = run(0x00000000, 64)            # power-on default delay, before any 'D' command
    log("power-on read delay: " + ("BAD REPLY" if r is None else f"errors {r[0]} of 512 words"))
    fails += r is None or r[0] != 0

    # read capture delay sweep: 64 bursts (2 KB) at each delay, keep the error-free one
    good = []
    for d in range(4):
        s.write(b"D" + bytes([d])); g = read(3)
        r = run(0x00000000, 64) if len(g) == 3 and g[0] == ord("d") and g[1] == d else None
        if r is None:
            log(f"read delay {d}: BAD REPLY"); continue
        log(f"read delay {d}: errors {r[0]} of 512 words" + (f", first at word {r[1]:06X} expected {r[2]:08X} got {r[3]:08X}" if r[0] else ""))
        if r[0] == 0:
            good.append(d)
    if not good:
        log("no read delay works"); log("RESULT: FAIL"); return
    dly = good[0]
    s.write(b"D" + bytes([dly])); read(3)
    log(f"using read delay {dly} (error-free delays: {good})")
    for seed in SEEDS:
        for n in ([4096, FULL] if seed == SEEDS[0] else [FULL]):
            r = run(seed, n)
            if r is None:
                log(f"seed {seed:08X}: BAD REPLY"); fails += 1; continue
            err, addr, exp, got, fc, cc, refs = r
            total_err += err
            log(f"seed {seed:08X}, {n * 32 // 1024:5d} KB: errors {err}"
                + (f", first at word {addr:06X} expected {exp:08X} got {got:08X}" if err else "")
                + f" | write {n * 32 / (fc / 27.0):.1f} MB/s, read {n * 32 / (cc / 27.0):.1f} MB/s at 27 MHz"
                + f" | refreshes {refs}")
            fails += err != 0
    log(f"total: {total_err} wrong words")
    log("RESULT: PASS" if fails == 0 else "RESULT: FAIL")


if __name__ == "__main__":
    main()
