"""Smallest example: build your own int8 network, upload it to NetSilcon-RV96, run it.

    python example_run_model.py COM7          (the board)
    python example_run_model.py FAKE          (software board, no hardware)

The network shape is yours: here 8 inputs -> 32 -> 4 outputs. Any int8 MLP works if its tiles
fit 512 weight rows per lane (rv96.Model checks the sizes, model.fits() the rows).
"""
import sys
import numpy as np
import rv96, rv96_host

port = sys.argv[1] if len(sys.argv) > 1 else "COM7"
if port == "FAKE":                                   # no board: use the software stand-in
    import serial, fake_board
    serial.Serial = fake_board.FakeSerial

# 1. a network: int8 weights (n_out x n_in), int16 biases, one shift per layer
rng = np.random.default_rng(0)
W1, b1 = rng.integers(-60, 60, (32, 8)), rng.integers(-500, 500, 32)
W2, b2 = rng.integers(-60, 60, (4, 32)), rng.integers(-500, 500, 4)
model = rv96.Model(W=[W1, W2], B=[b1, b2], S=[8, 8])         # hidden layer ReLU, last layer not
print("shape", model.shape, "| tiles and weight rows:", model.plan()[1], "of", rv96.W_DEPTH)

# 2. upload it (the firmware checks the CRC-32 and writes the weights into the 96 lanes)
link = rv96_host.Link(port, print)
status, crc, words, secs = link.load(model.stream())
print(f"upload: status {status} (0 = ok), CRC-32 {crc:08X}, {words} rows, {secs:.2f} s")

# 3. run it: 8 int8 inputs in, 4 int8 outputs back, plus the clock count of the chip
x = [10, -20, 30, 40, -50, 60, 70, -80]
y, clocks = link.infer(x, 4)
print("chip  :", y, f"({clocks} clocks)")
print("python:", model.forward(x)[0].tolist())
