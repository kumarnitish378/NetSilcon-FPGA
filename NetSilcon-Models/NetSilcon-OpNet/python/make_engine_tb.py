"""
UART-level Icarus testbench for the loadable equation engine (fpga/engine/), generated from the
model files. It uploads programs at run time and checks every reply byte against the Python
emulator (python/engine_compile.py):

  1. info on an empty chip
  2. upload drive_opnet_k2 -> slot 0, rover_opnet_k2 -> slot 1 (CRC-32 must match)
  3. a corrupted upload -> slot 2: refused (status 1), a run on slot 2: refused (E3)
  4. N vectors per program, interleaved between slot 0 and slot 1
  5. info again (valid bits, lengths, CRCs)
  6. reload: rover program into slot 0, run rover vectors on slot 0
  7. a frame with a bad checksum: refused

    python3 make_engine_tb.py [--n 150]   -> fpga/engine/tb_opengine.v
"""
import argparse
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import engine_compile as EC  # noqa: E402
import opnet as O  # noqa: E402


def load(name):
    d = json.load(open(os.path.join(ROOT, "models", name.split("_")[0], f"{name}.json")))
    eq = O.Equation.from_json(d)
    words = EC.encode(EC.compile_eq(eq))
    return d, eq, words, EC.to_bytes(words)


def chk(bs):
    return sum(bs) & 0xFF


class Script:
    def __init__(self):
        self.L = []
        self.n_exp = 0

    def send(self, bs):
        self.pending = bs

    def expect(self, bs, mask=None, what=""):
        """send the pending frame and receive the reply at the same time. mask[i] False = don't care"""
        mask = mask or [True] * len(bs)
        self.L.append("    fork")
        self.L.append("      begin " + " ".join(f"send(8'h{b:02x});" for b in self.pending) + " end")
        self.L.append("      begin")
        for i, (b, m) in enumerate(zip(bs, mask)):
            if m:
                self.L.append(f"        recv(b); if (b !== 8'h{b:02x}) begin bad = bad + 1; if (bad < 8) $display(\"{what} byte {i}: got %h expected {b:02x}\", b); end")
            else:
                self.L.append("        recv(b);")
        self.L.append("      end")
        self.L.append("    join")
        self.n_exp += 1

    def info(self, slots):
        body = []
        for valid, n, crc in slots:
            body += [valid, n & 0xFF, n >> 8] + list(crc.to_bytes(4, "little"))
        self.send([0xE5])
        self.expect([0xE6] + body + [chk(body)], what="info")

    def upload(self, slot, data, crc=None, status=0):
        n = len(data) // 12
        c = EC.crc32(data)
        self.send([0xEA, slot, n & 0xFF, n >> 8] + list(data) + list((crc if crc is not None else c).to_bytes(4, "little")))
        body = [slot, status] + list(c.to_bytes(4, "little"))
        self.expect([0xEB] + body + [chk(body)], what=f"upload slot {slot}")

    def run(self, slot, x, y):
        x16 = [v & 0xFF for v in list(x) + [0] * (16 - len(x))]
        self.send([0xE1, slot] + x16 + [chk([slot] + x16)])
        yy = [v & 0xFF for v in list(y) + [0] * (4 - len(y))]
        self.expect([0xE2, slot] + yy + [0, 0, 0], mask=[True] * 6 + [False, False, False], what=f"run slot {slot}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--n", type=int, default=150)
    a = ap.parse_args()
    dd, deq, dw, db = load("drive_opnet_k2")
    rd, req, rw, rb = load("rover_opnet_k2")
    S = Script()
    S.info([(0, 0, 0)] * 4)
    S.upload(0, db)
    S.upload(1, rb)
    bad = bytearray(db); bad[100] ^= 0x10
    S.upload(2, bytes(bad), crc=EC.crc32(db), status=1)          # data damaged in transit
    S.send([0xE1, 2] + [0] * 16 + [2]); S.expect([0xE3], what="run on empty slot")
    rng = np.random.default_rng(5)
    Xd = np.vstack([[t["x"] for t in dd["test_vectors"][:a.n // 2]], rng.integers(-127, 128, (a.n - a.n // 2, 6))])
    Xr = np.vstack([[t["x"] for t in rd["test_vectors"][:a.n // 2]], rng.integers(0, 128, (a.n - a.n // 2, 16))])
    for xd, xr in zip(Xd, Xr):
        S.run(0, xd, EC.emulate(dw, xd)[:2])
        S.run(1, xr, EC.emulate(rw, xr)[:2])
    S.info([(1, len(dw), EC.crc32(db)), (1, len(rw), EC.crc32(rb)), (0, 0, 0), (0, 0, 0)])
    S.upload(0, rb)                                                # reload slot 0 with the other equation
    for xr in Xr[:20]:
        S.run(0, xr, EC.emulate(rw, xr)[:2])
    S.send([0xE1, 1] + [5] * 16 + [0x00]); S.expect([0xE3], what="bad checksum")
    runs = 2 * a.n + 20
    tb = ["`timescale 1ns/1ps", "module tb_opengine;", "  localparam CPB = 8;",
          "  reg clk = 0; always #5 clk = ~clk;", "  reg rx = 1; wire tx; wire [5:0] leds;",
          "  tangnano20k_opengine #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .leds(leds));",
          "  task send(input [7:0] d); integer j; begin",
          "    rx = 0; repeat (CPB) @(posedge clk);",
          "    for (j = 0; j < 8; j = j + 1) begin rx = d[j]; repeat (CPB) @(posedge clk); end",
          "    rx = 1; repeat (CPB) @(posedge clk); end endtask",
          "  task recv(output [7:0] d); integer j; begin",
          "    @(negedge tx); repeat (CPB + CPB / 2) @(posedge clk);",
          "    for (j = 0; j < 8; j = j + 1) begin d[j] = tx; repeat (CPB) @(posedge clk); end end endtask",
          "  integer bad; reg [7:0] b;",
          "  initial begin", "    bad = 0; repeat (20) @(posedge clk);"]
    tb += S.L
    tb += [f"    $display(\"engine top: {runs} runs (2 programs, uploaded at run time), 3 uploads + 1 damaged upload, 2 info, 2 refusals: %0d errors\", bad);",
           "    $display(\"RESULT: %s\", bad == 0 ? \"PASS\" : \"FAIL\");", "    $finish;", "  end",
           "  initial begin #2000000000; $display(\"TIMEOUT\"); $finish; end", "endmodule"]
    out = os.path.join(ROOT, "fpga", "engine", "tb_opengine.v")
    open(out, "w").write("\n".join(tb) + "\n")
    print(f"wrote fpga/engine/tb_opengine.v ({runs} runs)")


if __name__ == "__main__":
    main()
