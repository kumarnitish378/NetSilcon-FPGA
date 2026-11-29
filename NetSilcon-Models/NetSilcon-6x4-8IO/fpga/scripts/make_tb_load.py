"""Write the .mem files tb_load.v needs, from models/<app>/<app>.json (run from fpga/sim/)."""
import json, os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "python", "model"))
from nn8 import crc16, image
for name in ("motor_diag", "greenhouse"):
    m = json.load(open(os.path.join(ROOT, "models", name, f"{name}.json")))
    img = image(m["weights"], m["biases"], m["shifts"])
    c = crc16(img)
    assert f"{c:04X}" == m["crc16"]
    full = img + bytes([c >> 8, c & 0xFF])
    open(f"{name}_image.mem", "w").write("\n".join(f"{b:02x}" for b in full) + "\n")
    pk = lambda v: "".join(f"{x & 255:02x}" for x in reversed(v))
    open(f"{name}_tin.mem", "w").write("\n".join(pk(t[:8]) for t in m["tests"]) + "\n")
    open(f"{name}_tout.mem", "w").write("\n".join(pk(t[8:16]) for t in m["tests"]) + "\n")
    print(name, "CRC", m["crc16"])
