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

## NetSilcon-RV96 (PicoRV32 controller + 96-lane NPU; the network shape comes from the model)

No models of its own: it runs other folders' models from their JSON files, converted to the RV96 model
stream by `python/rv96.py` (CRC-32 of that stream below).

| Model | Source | Stream CRC-32 | Weight words | Result (board 10 Dec 2026; simulation before) |
|---|---|---|---|---|
| rover (64x6) | `../NetSilcon-64x6/models/rover/rover.json` | 2C634A6D | 414 / 512 | board: 1,000 golden vectors, 0 mismatches, 1,622 clocks = 60.1 µs |
| maze, pump_health, synthetic, stress (64x6) | `../NetSilcon-64x6/models/<name>/<name>.json` | E814520F, 66B8AAB5, D94A254D, B34B06C4 | 414 | board: all golden vectors (3,200), 0 mismatches; maze model drove the simulated rover through 6 unseen mazes, 6 solved, 7,199 decisions, 0 mismatches |
| LM-0 pump chat v2 | `../NetSilcon-LM-0/models/pump/pump.json` | CBA3B9DB | 456 | board: 14 / 14 answers identical to Python (360 characters), 2,197 clocks per character |
| wide96 (synthetic 24-96-160-64-12, tiled) | built by `rv96.wide96()` | 9697E736 | 450 | board: 2,000 random vectors, 0 mismatches, 1,279 clocks |

Gowin EDA: logic 52 %, BSRAM 35 / 46, DSP 24 / 24, Fmax 69.9 MHz. Log: `NetSilcon-RV96/results/logs/20261210_001621_board_all.log`.

SDRAM step 1 (`NetSilcon-RV96/sdram/`, 10 Dec 2026): own controller for the built-in 8 MB SDRAM; board test 0 errors over
5 x 8 MB, 53.6 MB/s write, 57.2 MB/s read at 27 MHz. Log: `NetSilcon-RV96/sdram/results/logs/20261210_005440_sdram_board.log`.

Weights from the SDRAM (step 2, 10 Dec 2026): stream version 2, copy engine, chunked layers (keep / no_drain).
Board: a 1024-1024-1024-256 model with 2,361,600 parameters, 100/100 random vectors identical to Python,
41.7 ms per inference (56.6 M weights/s); LM-0 from the SDRAM 14/14; version-1 tests unchanged (PASS).
Gowin logic 43 %, Fmax 70.5 MHz (place_option 1). Logs: `NetSilcon-RV96/results/logs/20261210_224248_board_stream.log`,
`20261210_224656_board_all.log`.

Each model folder's `README.md` has inputs, outputs, training method and full results.


## NetSilcon-LM-1 (`NetSilcon-Models/NetSilcon-LM-1/`, 11 Dec 2026)
1.6 M parameter character LM (512 -> 1024 -> 1024 -> 42, ctx 32, emb 16), LM-0's corpus and grader, runs on
RV96 with weights in the SDRAM. Grader: seen 260/260, held-out 146/260 (LM-0: 250/260, 138/260).
Board: 14/14 + 104/104 answers identical to Python, 30.2 ms per character. nslm CRC-32 55A19A62, RV96 stream CRC 67F27975.
Log: `NetSilcon-RV96/results/logs/20261211_073519_board_lm1.log`.

## NetSilcon-Llama: stories260K on RV96 (`NetSilcon-Models/NetSilcon-Llama/`, 12 Dec 2026)
Pretrained llama2.c model (Karpathy, MIT): dim 64, 5 layers, 8 heads, vocab 512, 260,032 parameters.
Board: 4/4 stories x 120 tokens identical to the Python int8 reference, 1.2 tokens/s. RV96 stream version 3
(kind 4), CRC-32 4BD620CE. Log: `NetSilcon-RV96/results/logs/20261212_083002_board_llama.log`.
RV32IM (hardware mul/div) failed on the board; the build is RV32I with software mul/div.
Firmware v3 (13 Dec 2026): attention, RoPE and SiLU gate on the lanes (reference `python/l2c_lane.py`,
LaneRopeModel), stream CRC-32 7B8A1447. Board: 4/4 x 120 tokens identical, 18.7 tokens/s; 248 tokens 14.2 tokens/s.
Log: `NetSilcon-RV96/results/logs/20261213_004115_board_llama_lanes.log`.
