# NetSilcon-OpNet: a network that learns an equation instead of weights

An operator network is the logic gate network idea (`NetSilcon-6x4-LGNs`) one level up.
- In a logic gate network every node learns **which gate** it is (AND, OR, XOR...).
- Here every node learns **which maths operation** it is, which two signals feed it, and four constants:

```
node = op( s1 * a + c1 , s2 * b + c2 )      op in {add, mul, min, max}
                                             a, b = any input or any earlier node
output = c + w1 * node_i + w2 * node_j + ...  (a short sum, pruned to a few terms)
```

After training the network is frozen into a short program: one line per node, readable by a
person. In hardware it is a fixed datapath with the constants baked in: adders, multipliers and
comparators, **no weight memory**.

Status, 3 Dec 2026: **both equations run together on the Tang Nano 20K**, bit-exact with Python, after
their constants were shortened to shift-and-add form (37 % logic, 14.5 of 24 DSP, no block RAM). From the
board they drove the simulated rovers: 6 waypoint missions and 4 LiDAR drives, 9,082 decisions, 0 mismatches.

## Two experiments, same tasks as existing NetSilcon models

| | Waypoint driving (new task) | LiDAR obstacle avoidance (the NetSilcon-64x6 rover task) |
|---|---|---|
| Inputs → outputs | 6 → steer, throttle | 16 LiDAR sectors → speed, steering |
| Teacher | ArduPilot-Rover-style expert: L1 steering + speed PI with feed-forward | the 64x6 rover's driving rules (soft-argmax over gaps) |
| Learned equation | **22 nodes** (11 mul, 6 add, 4 min, 1 max) + 16 output terms, about 106 constants | **39 nodes** (15 mul, 5 add, 10 min, 9 max) + 24 output terms, about 182 constants |
| Comparison network | 64x6 shape, 22,928 parameters, same data | the trained 64x6 rover model, 22,928 parameters |
| Result | **about as good as the expert and the 64x6 network** | **clearly worse**: 6 crashes in 80 drives, 17 to 30 % less distance |

### Waypoint driving (`results/results_drive.txt`)

Test missions use seeds 900000+, never used in training. Sensor noise is 1x unless stated.

| Test | Driver | Done | Cross-track mean | Max |
|---|---|---|---|---|
| 50 random missions | expert | 50/50 | 0.462 m | 4.78 m |
| | **equation, 22 nodes** | **50/50** | **0.516 m** | 4.67 m |
| | 64x6 network | 50/50 | 0.463 m | 5.01 m |
| 50 random, 300 kg | expert | 50/50 | 0.425 m | 5.23 m |
| | **equation** | **50/50** | **0.458 m** | 4.89 m |
| | 64x6 network | 49/50 | 0.471 m | 5.54 m |
| 50 random, slopes ±12 % (trained up to ±8 %) | expert | 50/50 | 0.411 m | 5.24 m |
| | **equation** | **50/50** | **0.475 m** | 4.95 m |
| | 64x6 network | 50/50 | 0.416 m | 5.20 m |
| 50 random, 3x sensor noise | expert | 50/50 | 0.445 m | 4.88 m |
| | **equation** | **50/50** | **0.500 m** | 4.28 m |
| | 64x6 network | 50/50 | 0.444 m | 4.88 m |
| square 30 m, 10 starts | expert / equation / 64x6 | 10/10 each | 0.592 / **0.555** / 0.588 m | |
| zigzag, 10 starts | expert / equation / 64x6 | 10/10 each | 0.902 / **0.882** / 0.894 m | |

What this shows:
- The equation finishes every test mission. The 64x6 network missed 1 of 50 at 300 kg.
- On random missions its average cross-track error is 8 to 16 % higher than the expert's.
- On the square and zigzag courses it tracks slightly better than both.
- Speed error is within 0.02 m/s of the expert in every test.

### LiDAR obstacle avoidance (`results/results_rover_opnet.txt`)

This uses the 64x6 test protocol: 120 s drives with the safety stop on.

| Test | Driver | Crashes | Stuck | Avg distance |
|---|---|---|---|---|
| 4 worlds × 20 starts, supervisor ON | teacher rules | 0/80 | 0/80 | 47.7 m |
| | 64x6 network | 0/80 | 0/80 | 46.9 m |
| | **equation, 39 nodes** | **6/80** (all in corner_trap) | 0/80 | **33.0 m** |
| 40 unseen worlds, supervisor ON | teacher rules | 0/40 | 0/40 | 38.2 m |
| | 64x6 network | 0/40 | 1/40 | 37.9 m |
| | **equation** | **0/40** | 0/40 | **31.3 m** |
| 4 worlds × 20 starts, supervisor OFF | teacher rules | 0/80 | 52/80 | 26.2 m |
| | 64x6 network | 0/80 | 68/80 | 13.0 m |
| | **equation** | 0/80 | **80/80** | **3.8 m** |

Action agreement with the teacher (64x6 measure: same speed sign and steering within 0.2) is
**33.4 %**, against 89.8 % for the int8 64x6 network. The teacher's steering is a soft argmax
over 8 gap scores, a decision rather than a smooth law, and a short equation does not capture it
well. The speed part is learned well: speed MAE is 0.083, and the first version of the equation
rediscovered the teacher's "clearance ahead = min(S07, S08)" by itself.

**Conclusion:** a learned equation can replace a 22,928-parameter network when the behaviour
behind it is a compact control law, as in waypoint driving. It is the wrong tool for a decision
over many alternatives (pick the best gap out of 8), where the weight network stays far better.

## Short constants: both equations on one chip (`python/short_constants.py`)

With full 14-bit constants the two equations needed 174 % of the FPGA's logic, because every constant
multiply was built from logic. Now every scale constant is a sum of **at most 2 signed powers of two**,
so a constant multiply is one shift and one add. Offsets snap to the 10-bit grid. Then the
constants were tuned again with the structure frozen (straight-through rounding). The generator
writes these constants as shifts in the Verilog.

| | Full constants (`*_opnet.json`) | Short constants (`*_opnet_k2.json`) |
|---|---|---|
| Gowin, both equations + UART | 36,100 logic cells, 174 %: does not fit | **7,643 / 20,736 (37 %)**, 321 registers, 14.5 / 24 DSP, no block RAM |
| Timing, one pass | (drive alone: 155 logic levels, 6.48 MHz) | 80 logic levels, **13.6 MHz** (the top waits 16 clocks at 27 MHz) |
| Drive, 50 random missions: cross-track mean | 0.516 m (expert 0.462 m) | **0.181 m**, 50/50 finished |
| Drive, all 220 test missions finished | 220 / 220 | 220 / 220 |
| LiDAR, 4 worlds × 20 starts | 6 crashes, 33.0 m | **0 crashes**, 33.0 m |
| LiDAR, 40 unseen worlds | 0 crashes, 31.3 m | 0 crashes, 30.5 m |

Read the drive row with care. After rounding and re-tuning, the drive equation no longer copies the
expert closely (steering MAE vs expert 0.076, was 0.016). It became a **stiffer controller**: it tracks
the line 2.6× tighter than the expert, but moves the steering about 57 % more per step (0.058 vs 0.037;
`results/short_constants_drive_k2.txt`). Saturated steering stayed rare (0.2 % of steps). On a real rover
that extra steering activity would need checking against the actuator's limits.

### On the Tang Nano 20K, both equations (`results/logs/20261203_212306_board_both_k2.log`, `..._212654_board_lidar_k2.log`)

| Check | Result |
|---|---|
| Info block | drive 6 → 2, 22 nodes; LiDAR 16 → 2, 39 nodes; both match their model files |
| Vectors over USB | drive 3,000 / 3,000, LiDAR 3,000 / 3,000 bit-exact, 0 link retries |
| Board drives the waypoint rover | 6 missions, all finished, 4,282 decisions, 0 mismatches, identical to Python |
| Board drives the LiDAR rover | 4 worlds × 60 s, 0 crashes, 4,800 decisions, 0 mismatches, identical to Python (supervisor and safety stop on the PC) |

## Loadable equation engine: one bitstream, equations uploaded (`fpga/engine/`, 4 Dec 2026)

Until now a new equation meant new Verilog and a new bitstream. The engine is fixed hardware that
**runs an equation as a small program** uploaded over the UART, so it keeps NetSilcon's idea: fixed
chip, uploadable model. `python/engine_compile.py` turns a short-constant equation into instructions;
the engine executes them one by one with the same integer maths, so results stay bit-exact.

- 96-bit instruction: op (ADD, MUL, MIN, MAX, ACCSET, ACCADD, EMIT, END), destination, two operands.
  Each operand is `source × (±2^p1 ± 2^p2) + C` (or a constant), which is why only short-constant
  models compile. A full-constant model is refused with a clear message.
- 4 program slots × 256 instructions in block RAM, 256 × 18-bit value RAM, 6 clocks per instruction.
- Upload carries a CRC-32; a damaged upload leaves the slot invalid and runs on it are refused.

| Program | Instructions | Bytes | CRC-32 | Emulator vs integer model |
|---|---|---|---|---|
| `drive_opnet_k2.json` | 43 | 516 | 82AEFE6E | 21,000 vectors, 0 mismatches |
| `rover_opnet_k2.json` | 68 | 816 | 9D20D489 | 21,000 vectors, 0 mismatches |

| Check | Result |
|---|---|
| Icarus, board top over the UART | 320 runs, both programs uploaded at run time, damaged upload refused: PASS |
| Mutation test (`fpga/scripts/engine_mutation_test.sh`) | 9 / 9 faults caught |
| Gowin (`docs/gowin_reports/opengine*`) | 2,571 / 20,736 logic (13 %), 886 registers, 8 / 46 BSRAM, 3 / 24 DSP |
| Timing | **44.0 MHz**, meets the 27 MHz clock with no negative slack (hard-wired pair: 13.6 MHz, multi-clock) |
| Gowin power estimate | 161.9 mW total (122.8 mW static, 39.1 mW dynamic), estimate, not measured |
| One inference on the board | drive 256 clocks = 9.5 µs, LiDAR 406 clocks = 15.0 µs at 27 MHz |

### On the Tang Nano 20K (`results/logs/20261204_085805_engine_all.log`)

| Check | Result |
|---|---|
| Upload | drive → slot 0 (0.06 s), LiDAR → slot 1 (0.09 s), CRC matched; damaged upload → status 1, run refused |
| Vectors over USB | drive 3,000, LiDAR 3,000: 0 mismatches |
| Board drives the waypoint rover | 6 missions finished, 4,282 decisions, 0 mismatches, identical to Python |
| Board drives the LiDAR rover | 4 worlds × 60 s, 0 crashes, 4,800 decisions, 0 mismatches |
| Swap without reflashing | LiDAR program loaded into slot 0, 1,500 vectors, 0 mismatches |

The trade: the hard-wired pair computes in one long pass with many parallel multipliers (37 % logic);
the engine uses 13 % logic and 3 DSP, but runs instructions in sequence (9.5–15 µs instead of < 1 µs).
Either is far faster than the 17 ms USB round trip of this test.

## How it was trained (`python/opnet.py`, `fit_equation`)

1. **Soft.** Every choice (op, source a, source b) is a softmax mix. The temperature falls from 1 to
   0.05. Each output is a learned sum over all nodes, with an L1 penalty.
2. **Hard.** The forward pass uses only the strongest choice. Gradients flow through the softmax
   (straight-through).
3. **Prune and tune.** Each output sum keeps its largest terms by contribution (drive: 16 then 8 per
   output; rover: 24 then 12). The kept weights are refitted by least squares, then only the
   constants are tuned with the structure frozen.
4. **Pick a restart.** 6 restarts per round, half with learned wiring and half with fixed random
   wiring (like the logic gate networks). The pick is by a closed-loop drive score in **training**
   worlds or missions.
5. **DAgger.** 2 rounds: the learned drivers drive, the teacher labels what they met, retrain.

All gradients are hand-written in numpy and checked against finite differences.

What did not work, kept for the record:
- **Each output = one chosen node.** The first version collapsed to 1 to 8 nodes. Its steering
  agreement was 15 to 17 %, and it did not even find the 4-term linear throttle law: 0.12 to 0.17
  MAE, against 0.043 for plain least squares.
- **The fix was the output sum.** A learned sum over all nodes, pruned later, gives every node a
  gradient, like the group sums of the logic gate networks.

## Integer maths and Verilog

The integer maths is bit-exact between `Equation.forward_int`, the Verilog and the browser copy:
- inputs are 8-bit codes;
- node values are fixed point with 10 fractional bits, clamped to ±4;
- scale constants have 14 fractional bits;
- outputs are value × 127, clamped to ±127.

`python/gen_verilog.py` writes one combinational module per equation. Every wire is sized from a
proven value bound.

| Check | drive_opnet | rover_opnet |
|---|---|---|
| Icarus, 1,000 golden + 20,000 random vectors | 21,000 / 21,000, 0 mismatches | 21,000 / 21,000, 0 mismatches |
| Mutation test (`fpga/scripts/mutation_test.sh`) | 6/6 caught | 5/5 caught (clamp never reached: n/a) |
| On the board | 3,000 vectors + 4,319 driving decisions, 0 mismatches | not built (does not fit together with drive) |
| Datapath (from the generator, before synthesis) | 11 multipliers (≤ 14×15 bit), 59 constant multiplies, 124 adders, 43 comparators | 15 multipliers (≤ 15×15 bit), 100 constant multiplies, 205 adders, 75 comparators |
| Weight memory | none | none |

The board top (`fpga/board/tangnano20k_opnet.v`) puts the equation behind the USB UART:
`E1 sel x0..x15 chk` → `E2 sel y0 y1 chk`, `E5` → info. Icarus checked it at UART level (300 frames,
the info block and a bad-checksum frame: 0 errors).

### On the Tang Nano 20K (3 Dec 2026, `results/logs/20261203_205357_board_drive.log`)

| Check | Result |
|---|---|
| Gowin EDA, drive equation + UART (`docs/gowin_reports/opnet_drive.rpt.txt`) | logic 6,788 / 20,736 (33 %: 4,888 LUT, 1,900 ALU), 241 registers, **DSP 24 / 24**, no block RAM |
| Timing (`docs/gowin_reports/opnet_drive_fmax.txt`) | one pass through the equation: 155 logic levels, **Fmax 6.48 MHz** (about 154 ns). The top holds the inputs for 16 clocks at 27 MHz (593 ns) before it takes the answer, so the single-clock timing report fails by design |
| Info block | 6 inputs, 2 outputs, 22 nodes, matches the model file |
| Vectors over USB | **3,000 / 3,000 bit-exact** (1,000 golden + 2,000 random), 0 link retries |
| Board drives the simulated rover | 6 missions (square, zigzag, 4 random), all finished, **4,319 decisions, 0 mismatches**, every run identical to the Python run |
| USB round trip | 17.0 ms average |

**Both equations together do not fit:** Gowin synthesis needed 36,100 logic cells (19,288 LUT +
16,812 ALU), 174 % of the device (`RP0006`), so the LiDAR equation was not built. The cost is the
constant multiplies (100 in the LiDAR equation) with 14-bit constants, built from logic once the
24 DSP blocks are used. Ways to shrink it: shorter constants (trained for them), or one shared
multiplier stepping through the nodes.

Two Gowin lessons from this build: wires named `n<number>` clash with Gowin's own net names
(658 × `SP00018 error bus name set`; fixed by naming nodes `node<number>`), and memory words
(`x[i]`) on instance ports were replaced by plain registers.

## Files

| Path | What |
|---|---|
| `python/opnet.py` | operator network: training, pruning, `Equation` (float + integer maths, printing) |
| `python/rover_drive.py` | waypoint-driving simulator and the ArduPilot-Rover-style expert |
| `python/train_drive.py` | drive task: data, DAgger, equation restarts, 64x6 baseline, test drives |
| `python/train_rover_opnet.py`, `eval_rover_opnet.py` | LiDAR task, with the NetSilcon-64x6 teacher, data and tests |
| `python/gen_verilog.py`, `make_board.py`, `opnet_host.py` | Verilog generator, board top + UART testbench, PC host tool |
| `models/drive/drive_opnet.json` | the drive equation: program, constants, 1,000 golden vectors |
| `models/drive/drive_64x6.json` | the comparison network (runs on the NetSilcon-64x6 bitstream; signed inputs split into x+, x−) |
| `models/rover/rover_opnet.json` | the LiDAR equation |
| `fpga/gen/*.v`, `fpga/board/`, `fpga/tb/`, `fpga/scripts/` | generated Verilog, board top, testbenches, scripts |
| `python/engine_compile.py`, `engine_host.py`, `make_engine_tb.py` | equation → engine program compiler and emulator, PC host tool, testbench generator |
| `fpga/engine/` | loadable engine core, UART top, Gowin script |

## Rebuild and check

```bash
cd python
python3 train_drive.py                       # about 1 hour on 2 cores: data, 3 rounds, test drives
python3 train_rover_opnet.py --fresh --dagger 2   # about 1 hour
python3 eval_rover_opnet.py                  # about 15 minutes
cd ..
bash fpga/scripts/run_sim.sh models/drive/drive_opnet.json        # 21,000 vectors bit-exact
bash fpga/scripts/mutation_test.sh models/drive/drive_opnet.json
bash fpga/scripts/run_sim_top.sh                                  # board top over the UART
# board (Windows): gw_sh fpga/board/gowin_opnet.tcl, program impl/pnr/opnet.fs, then
python python/opnet_host.py COM7 all                              # info, 3,000 vectors, 6 rover missions

# loadable engine
python3 python/engine_compile.py models/drive/drive_opnet_k2.json models/rover/rover_opnet_k2.json
bash fpga/scripts/run_engine_sim.sh                               # 320 runs over the UART
bash fpga/scripts/engine_mutation_test.sh                         # 9 faults
# board (Windows): gw_sh fpga/engine/gowin_opengine.tcl, program opengine.fs, then
python python/engine_host.py COM7 all                             # upload, vectors, both rovers, reload
```

## Limits

- The board runs are hardware-in-the-loop with a simulated rover; no real rover yet. Only the
  short-constant LiDAR equation has run on the board (the full-constant one does not fit).
- The drive equation is readable line by line, but it is **not the expert's formula**. Training
  found its own approximation: 11 products of shifted inputs instead of L1 geometry and a PI law.
- Both equations need the rover's control loop around them. The integral of the speed error
  (drive) and the supervisor and safety stop (LiDAR) are computed outside the equation.
- With the hard-wired designs a new job needs a new bitstream. The loadable engine removes that, but
  only for short-constant equations of up to 256 instructions and 16 inputs, 4 outputs.
- The engine power figure is Gowin's estimate; nothing was measured.
