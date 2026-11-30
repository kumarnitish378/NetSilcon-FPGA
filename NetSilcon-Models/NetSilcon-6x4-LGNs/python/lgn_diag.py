"""LGN UART diagnosis: how many reply bytes come back for batches of 1, 2, 4, 8, 16 requests."""
import sys, time, serial
sp = serial.Serial(sys.argv[1], 115200, timeout=1.5)
time.sleep(0.2); sp.reset_input_buffer()
sp.write(b"\xA6"); print("info", sp.read(3).hex(" "))
for n in (1, 1, 2, 4, 8, 16):
    sp.reset_input_buffer()
    req = b"".join(bytes([0xA5, 0, 10 * k, 20, 30, 40]) for k in range(n))
    t = time.time(); sp.write(req); r = sp.read(3 * n)
    print(f"batch {n:2d}: {len(r):3d} of {3 * n} bytes in {1000 * (time.time() - t):.0f} ms: {r.hex(' ')}")
# paced: one request every 1 ms, no waiting for replies
sp.reset_input_buffer()
for k in range(16):
    sp.write(bytes([0xA5, 0, 10 * k, 20, 30, 40])); sp.flush(); time.sleep(0.001)
r = sp.read(48); print(f"paced 16: {len(r)} of 48 bytes: {r.hex(' ')}")
