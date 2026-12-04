# Model index

Every trained model in this repository. Parameters = weights + biases (the layer shifts are counted separately); every model of a shape has the same count. Regenerate the facts with `python tools/sync_website.py`.

## NetSilcon-6x4 (4 inputs, 2 outputs, 170 parameters, 201-byte image, CRC-16)

| Application | File | CRC-16 | Golden vectors | Result |
|---|---|---|---|---|
| Motor / ESC fault detection | `models/motor_fault/motor_fault.json` (built into the bitstream) | 5496 | 576 | 94.5 % int8 accuracy; 576/576 bit-exact on FPGA |
| Irrigation controller | `models/irrigation/irrigation.json` | 8F33 | 576 | 97.4 % int8 accuracy; 576/576 bit-exact |
| Rover driver v2 (4 LiDAR corner sectors) | `models/rover/rover.json` | 295B | 576 | 91.5 % action agreement; HIL 9,600 decisions, 0 mismatches |
| Rover driver v1 | `models/rover/rover_v1.json` | F5C2 | 576 | 95.5 % agreement; drives worse in closed loop than v2 |

## NetSilcon-64x6 (16 inputs, 16 outputs, 22,928 parameters, 23,335-byte image, CRC-32)

| Application | File | CRC-32 | Golden vectors | Result |
|---|---|---|---|---|
| Rover controller (16 LiDAR sectors -> speed, steering) | `models/rover/rover.json` | 3A81C867 | 1000 | 89.8 % int8 action agreement; HIL 19,200 decisions, 0 mismatches; 8 drives 0 crashes |
| Maze driver (16 LiDAR sectors -> speed, steering, right-hand rule) | `models/maze/maze.json` | CA0156C9 | 1000 | Simulation: 72/80 unseen mazes solved, 0 crashes (rover model 38/80); Verilog 1,200 vectors bit-exact. Board 30 Nov 2026: 1,000 golden 0 mismatches; FPGA in the loop 27/30 unseen mazes solved, 0 crashes, 80,539 decisions 0 mismatches |
| Pump vibration health, EXAMPLE (synthetic data, 16 features -> 4 classes), `train_csv.py` | `models/pump_health/pump_health.json` | 6579E12F | 1000 | int8 95.2 % on 2,000 held-out rows (float 95.5 %); Verilog 1,200 vectors bit-exact. Board 30 Nov 2026: 1,000 golden 0 mismatches, damaged upload refused |
| Synthetic test model (built into the bitstream) | `models/synthetic/synthetic.json` | 6F4225BF | 1000 | 1,000 golden + 2,000 random vectors, 0 mismatches |
| Stress test model (extreme weights and biases) | `models/stress/stress.json` | 732C18C9 | 200 | 200 vectors, 0 mismatches; proves the 24-bit accumulator |

## NetSilcon-OpNet (experiment series: operator networks, a learned equation instead of weights)

Each model is a frozen equation (`models/<app>/<name>.json`: program, constants, 1,000 golden vectors)
turned into a fixed Verilog datapath by `python/gen_verilog.py`; no weight memory, no model upload.

| Application | File | Nodes | Golden vectors | Result |
|---|---|---|---|---|
| Waypoint driving (6 inputs -> steer, throttle), ArduPilot-Rover-style expert | `models/drive/drive_opnet.json` | 22 (+16 output terms) | 1000 | 220 unseen test missions: finished all (64x6 network 219/220); cross-track 0.516 m vs expert 0.462 m, 64x6 0.463 m (50 random); Icarus 21,000 vectors bit-exact; mutation 6/6. Board 3 Dec 2026: 3,000 vectors + 4,319 rover-driving decisions, 0 mismatches; Gowin 33 % logic, 24/24 DSP, no BSRAM |
| Waypoint driving, comparison network (64x6 shape, inputs split +/-) | `models/drive/drive_64x6.json` | 22,928 params | 1000 | see above; CRC-32 73A73FF5 |
| LiDAR obstacle avoidance (the 64x6 rover task) | `models/rover/rover_opnet.json` | 39 (+24 output terms) | 1000 | 33.4 % action agreement (64x6: 89.8 %); 6/80 crashes, 33.0 m (64x6: 0/80, 46.9 m); 40 unseen worlds 0 crashes 31.3 m (64x6 37.9 m); Icarus 21,000 vectors bit-exact |

| Waypoint driving, short constants (≤ 2 powers of two each) | `models/drive/drive_opnet_k2.json` | 22 (+16) | 1000 | 220/220 test missions, cross-track 0.181 m (stiffer: 57 % more steering activity than the expert); board 3,000 vectors + 4,282 driving decisions, 0 mismatches |
| LiDAR obstacle avoidance, short constants | `models/rover/rover_opnet_k2.json` | 39 (+24) | 1000 | 0/80 crashes, 33.0 m; 40 unseen 0 crashes 30.5 m; board 3,000 vectors + 4,800 driving decisions, 0 mismatches |

With full constants both equations needed 174 % of the logic; the short-constant pair fits together on the Tang Nano 20K: 37 % logic, 14.5/24 DSP, no BSRAM, 13.6 MHz single pass (3 Dec 2026).

**Loadable engine (4 Dec 2026, `fpga/engine/`):** one fixed bitstream runs either equation as a program uploaded over the UART (`python/engine_compile.py`). drive_opnet_k2 = 43 instructions, 516 bytes, CRC-32 82AEFE6E; rover_opnet_k2 = 68 instructions, 816 bytes, CRC-32 9D20D489; full-constant models are refused. Gowin 13 % logic, 8/46 BSRAM, 3/24 DSP, Fmax 44.0 MHz. Board: 7,500 vectors and 9,082 driving decisions, 0 mismatches; 9.5 µs / 15.0 µs per inference; damaged upload refused; program swapped between slots without reflashing.

Each model folder's `README.md` has inputs, outputs, training method and full results.
