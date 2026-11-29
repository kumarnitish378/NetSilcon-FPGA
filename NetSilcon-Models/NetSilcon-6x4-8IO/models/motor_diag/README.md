# motor_diag: BLDC motor diagnosis, 8 classes (built into the bitstream)

8 sensor readings -> one of 8 states. The chip's `class` byte is the answer.
Data: synthetic rules in `python/model/apps.py` (`motor_make`): a healthy 24 V BLDC motor model,
then one fault per sample (30 % healthy, 10 % each fault). Replace with real logs when available.

| Class | Signature in the data |
|---|---|
| 0 HEALTHY | normal current, speed, temperature, vibration |
| 1 BIND | speed falls to 25..60 %, current x1.15..1.4 |
| 2 COOLING | winding 25..50 C hotter than current and ambient explain |
| 3 UNDERVOLT | supply 10..16 V, ripple 6..12 %, current at least 6 A |
| 4 OVERVOLT | supply 28.5..31.5 V |
| 5 BEARING | vibration 6..15 mm/s, winding +5..12 C |
| 6 PHASE_LOSS | current imbalance 15..30 %, vibration 3..6 mm/s |
| 7 OVERLOAD | load 100..125 %, current 16..20 A, speed reduced |

## Inputs

| | Name | Unit | Range (q = value / range x 127) |
|---|---|---|---|
| x0 | current | A | 0 .. 25 |
| x1 | voltage | V | 0 .. 32 |
| x2 | speed | rpm | 0 .. 6000 |
| x3 | winding_temp | C | 0 .. 130 |
| x4 | vibration | mm/s | 0 .. 20 |
| x5 | ambient | C | 0 .. 60 |
| x6 | imbalance | % | 0 .. 30 |
| x7 | ripple | % | 0 .. 20 |

## Results

Trained with `python make_model.py motor_diag` (numpy, Adam, 30,000 synthetic samples, best of 3 seeds
on 4,000 validation samples), quantized to int8 weights, int16 biases and shifts [7, 6, 7, 7, 6].
Test: 4,000 samples never used in training. Float 99.90 %, int8 99.85 %.

Per-class recall on the test set (int8 chip maths):

| | Output | Int8 result |
|---|---|---|
| y0 | HEALTHY | 99.92 % (1188 / 1189) |
| y1 | BIND | 99.22 % (384 / 387) |
| y2 | COOLING | 99.74 % (391 / 392) |
| y3 | UNDERVOLT | 100.00 % (397 / 397) |
| y4 | OVERVOLT | 100.00 % (438 / 438) |
| y5 | BEARING | 100.00 % (376 / 376) |
| y6 | PHASE_LOSS | 99.75 % (404 / 405) |
| y7 | OVERLOAD | 100.00 % (416 / 416) |

The classes are cleanly separated by construction, so this score shows that training, quantization and the hardware work; it is not a claim about real motors.

Model file: `motor_diag.json`, CRC-16 **612F**, 576 golden vectors (512 test samples, all-0,
all-127, 62 random). Verilog: 0 mismatches in simulation (`results/logs/sim_*.log`).
On the Tang Nano 20K (30 Nov 2026): 576 / 576 vectors bit-exact
(`results/logs/hw_20261130/`). Full training log: `results/logs/train_motor_diag.log`.
