# Model index

Every trained model in this repository. Parameters = weights + biases (the layer shifts are counted separately); every model of a shape has the same count. Regenerate the facts with `python tools/sync_website.py`.

## NetSilcon-6x4 (4 inputs, 2 outputs, 170 parameters, 201-byte image, CRC-16)

| Application | File | CRC-16 | Golden vectors | Result |
|---|---|---|---|---|
| Motor / ESC fault detection | `models/motor_fault/motor_fault.json` (built into the bitstream) | 5496 | 576 | 94.5 % int8 accuracy; 576/576 bit-exact on FPGA |
| Irrigation controller | `models/irrigation/irrigation.json` | 8F33 | 576 | 97.4 % int8 accuracy; 576/576 bit-exact |
| Rover driver v2 (4 LiDAR corner sectors) | `models/rover/rover.json` | 295B | 576 | 91.5 % action agreement; HIL 9,600 decisions, 0 mismatches |
| Rover driver v1 | `models/rover/rover_v1.json` | F5C2 | 576 | 95.5 % agreement; drives worse in closed loop than v2 |

## NetSilcon-6x4-8IO (8 inputs, 8 outputs, 236 parameters, 273-byte image, CRC-16)

| Application | File | CRC-16 | Golden vectors | Result |
|---|---|---|---|---|
| BLDC motor diagnosis, 8 classes, synthetic data (built into the bitstream) | `models/motor_diag/motor_diag.json` | 612F | 576 | 99.85 % int8 accuracy (float 99.90 %); Verilog 576 vectors bit-exact in 3 modes; **board 576/576 bit-exact** (30 Nov 2026) |
| Greenhouse controller, 8 ON/OFF outputs, synthetic data | `models/greenhouse/greenhouse.json` | 57A7 | 576 | 90.96 % int8 per-output accuracy, all 8 right on 43.7 % (float 93.49 %); **board: uploaded with CRC check, 576/576 bit-exact** (30 Nov 2026) |

## NetSilcon-64x6 (16 inputs, 16 outputs, 22,928 parameters, 23,335-byte image, CRC-32)

| Application | File | CRC-32 | Golden vectors | Result |
|---|---|---|---|---|
| Rover controller (16 LiDAR sectors -> speed, steering) | `models/rover/rover.json` | 3A81C867 | 1000 | 89.8 % int8 action agreement; HIL 19,200 decisions, 0 mismatches; 8 drives 0 crashes |
| Maze driver (16 LiDAR sectors -> speed, steering, right-hand rule) | `models/maze/maze.json` | CA0156C9 | 1000 | Simulation: 72/80 unseen mazes solved, 0 crashes (rover model 38/80); Verilog 1,200 vectors bit-exact. Board 30 Nov 2026: 1,000 golden 0 mismatches; FPGA in the loop 27/30 unseen mazes solved, 0 crashes, 80,539 decisions 0 mismatches |
| Pump vibration health, EXAMPLE (synthetic data, 16 features -> 4 classes), `train_csv.py` | `models/pump_health/pump_health.json` | 6579E12F | 1000 | int8 95.2 % on 2,000 held-out rows (float 95.5 %); Verilog 1,200 vectors bit-exact. Board 30 Nov 2026: 1,000 golden 0 mismatches, damaged upload refused |
| Synthetic test model (built into the bitstream) | `models/synthetic/synthetic.json` | 6F4225BF | 1000 | 1,000 golden + 2,000 random vectors, 0 mismatches |
| Stress test model (extreme weights and biases) | `models/stress/stress.json` | 732C18C9 | 200 | 200 vectors, 0 mismatches; proves the 24-bit accumulator |

## NetSilcon-6x4-LGNs (experiment series: 4 inputs, 2 outputs, logic gate networks, no weights)

Each model is a frozen gate netlist (`models/<model>/netlist.npz`) exported to combinational Verilog; there is
no model upload or CRC because the circuit is the bitstream.

| Model | Gates (4 layers) | Golden vectors | Result |
|---|---|---|---|
| `exp01_w180` | 720 | 4096 | 74.5 % both correct; Icarus 0 mismatches; core 875 LUT, 0 FF/BSRAM/DSP |
| `exp01_w360` | 1440 | 4096 | 80.5 %; Icarus 0 mismatches; core 1985 LUT, 0 FF/BSRAM/DSP |
| `exp01_w720` | 2880 | 4096 | 82.9 %; Icarus 0 mismatches; core 3914 LUT, 0 FF/BSRAM/DSP |
| `exp01_w1440` | 5760 | 4096 | 83.0 %; Icarus 0 mismatches; core 7385 LUT, 0 FF/BSRAM/DSP |

Simulation and yosys/nextpnr only; not built in Gowin EDA or run on hardware yet.

## NetSilcon-NF4x4 (rewirable neuron fabric: 16 inputs, 16 outputs, 16 blocks x 4 neurons; image 2,308 bytes, CRC-32)

Every network is an uploaded image (wiring + weights) for the same bitstream.

| Network | File | CRC-32 | Golden vectors | Result |
|---|---|---|---|---|
| motor_fault (6x4 model, built into the bitstream) | `models/motor_fault/motor_fault.json` | C4F2D5C7 | 576 | bit-exact in simulation, = NetSilcon-6x4 golden vectors |
| irrigation (6x4 model) | `models/irrigation/irrigation.json` | 2804EF04 | 576 | same |
| rover (6x4 model) | `models/rover/rover.json` | 68C06D64 | 576 | same |
| deep8 / wide32 / skip (synthetic) | `models/<name>/<name>.json` | 8D402311 / 5CCD0C1A / CF6334DD | 200 each | bit-exact in simulation |
| rnn / rnn3 (synthetic, recurrent) | `models/<name>/<name>.json` | C511D52F / 05CE862D | 200 / 100 (sequences) | bit-exact, also after a state clear |

On the board (30 Nov 2026, Gowin EDA build): all 8 networks uploaded and bit-exact, 2,728 vectors, 0 mismatches
(`results/logs/hw_testall_20261130_001026.log`).

## NetSilcon-LM-0 (character language model: 32-char context -> next char, 42 symbols, 27,834 parameters)

| Application | File | CRC-32 | Golden vectors | Result |
|---|---|---|---|---|
| Pump controller dialogue v2 (synthetic corpus, QAT) | `models/pump/pump.json` (built into the bitstream) | 8A7B9204 | 802 contexts + 14-question chat + UART test | Answer grader 96.2 % (trained wordings), 53.1 % (held-out wordings); Verilog 802/802 bit-exact, chat 392/392 chars, UART 137/137 bytes; **board (30 Nov 2026): 14/14 answers identical to Python** |
| Pump controller dialogue v1 (replaced) | `models/pump/pump_v1.json` | 59993775 | - | Answer grader 24.6 % / 11.5 %; kept for comparison |

Each model folder's `README.md` has inputs, outputs, training method and full results.
