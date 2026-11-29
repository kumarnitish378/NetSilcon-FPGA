# NetSilcon-6x4-8IO

**NetSilcon-6x4 with 8 inputs and 8 outputs.** Same idea, same maths, same hidden layers
(4 layers of 6 neurons), same UART protocol style, same safe model upload with CRC-16.
Only the input and output layers are wider:

```
NetSilcon-6x4      4 -> 6 -> 6 -> 6 -> 6 -> 2     144 weights + 26 biases = 170 parameters, 201-byte image
NetSilcon-6x4-8IO  8 -> 6 -> 6 -> 6 -> 6 -> 8     204 weights + 32 biases = 236 parameters, 273-byte image
```

The shape is fixed in hardware; every number (weights, biases, the 5 layer shifts) is loadable
at run time over USB serial. The chip also reports a decision: the **class** = index of the
largest of the 8 outputs. An app can instead read the 8 outputs as 8 independent ON/OFF
decisions (ON when the output > 0).

Status: **runs on the Tang Nano 20K** (30 Nov 2026): both models bit-exact on the board, upload with
CRC check works, the stand-alone self-test passes, and Gowin timing has 20 % margin.

---

## What changed compared to NetSilcon-6x4

| | NetSilcon-6x4 | NetSilcon-6x4-8IO |
|---|---|---|
| Shape | 4 → 6×4 → 2 | 8 → 6×4 → 8 |
| Parameters | 144 w + 26 b + 5 shifts | 204 w + 32 b + 5 shifts |
| Model image | 201 bytes + CRC-16 | 273 bytes + CRC-16 |
| Parameter port addresses | 0–143 w, 144–169 b, 170–174 shifts | 0–203 w, 204–235 b, 236–240 shifts |
| Multipliers | 72 (`PHASES = 2` in every layer) | 64 (**2 per neuron** in every layer: `PHASES = 4` for the 8-input layer, `3` for the 6-input layers) |
| Latency | 15 clocks = 0.56 µs at 27 MHz (measured on board) | 26 clocks = 0.96 µs at 27 MHz (measured on board) |
| Throughput | 1 input every 2 clocks | 1 input every 4 clocks (6.75 M inferences/s at 27 MHz) |
| Decision | `fault = y1 > y0` | `class` = argmax of 8 outputs (first wins a tie) |
| Inference frame | `A5 x0..x3` → `5A y0 y1 flags latency` | `A5 x0..x7` → `5A y0..y7 class latency` |
| Accumulator | 20-bit | 20-bit (worst case 32,767 + 8·127·127 = 161,799 < 524,287) |

Why 64 multipliers and not 102: with `PHASES = 2` everywhere this shape needs 24 + 3·18 + 24 = 102
multipliers, more than the 96 the GW2AR-18 has. `nn_layer.v` now accepts any number of phases
(a divisor of the input count). Using 2 multipliers per neuron in every layer needs 64, fewer than
NetSilcon-6x4's 72. Each layer also registers its selected inputs and weights before the multipliers
(one extra clock per layer, for timing, see below). Together that costs 11 clocks of latency against
NetSilcon-6x4. All modes give bit-identical results;
`FAST = 1` builds the fully parallel version (204 multipliers, 15 clocks) for a bigger chip.

---

## Results so far (all from `results/logs/`)

**On the board** (Tang Nano 20K, Gowin EDA bitstreams, 27 MHz, COM7 at 115200, 30 Nov 2026,
final design in `results/logs/hw_20261130_v2/`):

| Test | Result |
|---|---|
| Built-in `motor_diag`, 576 golden vectors over UART | **0 mismatches**, latency **26 clocks** on every vector (hardware counter), 16.9 ms round trip per inference (UART) |
| Demo scenarios (one example per class, cooling failure, bearing wear) | every row bit-exact, classes as in Python |
| Upload `greenhouse` with a wrong CRC | **refused** (status 1), built-in model kept |
| Upload `greenhouse` | loaded in **38 ms** round trip, then 576 vectors **0 mismatches** |
| Upload `motor_diag` again | loaded, 576 vectors **0 mismatches** |
| Stand-alone self-test, all 576 vectors back to back at full rate (1 every 4 clocks) | **`NetSilcon-6x4-8IO: PASS err=0x0000 n=0x240`** |

**Gowin EDA** (V1.9.11.03, `docs/gowin_reports/`):

| Design | Logic | Registers | BSRAM | DSP | Fmax (27 MHz needed) |
|---|---|---|---|---|---|
| UART + upload (`tangnano20k_uart`) | 9,791 / 20,736 (48 %) | 4,624 (30 %) | 1 / 46 | 24 / 24 | **32.321 MHz** (20 % margin) |
| Self-test (`tangnano20k_selftest`) | 10,269 (50 %) | 4,385 (28 %) | 9 / 46 | 24 / 24 | 31.875 MHz |

Two problems were found and fixed on the board (first run, same day, `results/logs/hw_20261130/`):

1. **Timing was too tight.** The first Gowin build reached only 27.165 MHz (0.6 % margin). The worst
   path started at layer 5's phase counter (fanout 1,221), went through the slice selector and a
   multiplier that Gowin had to build from logic (all 24 DSP blocks are in use) into the adders. Now
   every layer registers the selected slice of inputs and weights (`xs_r`, `ws_r` in `nn_layer.v`)
   one clock before the multipliers: 32.321 MHz, latency 21 -> 26 clocks, same results.
2. **The self-test failed with constant weights.** The first self-test build tied the parameter port
   to 0, so the weights were constants and Gowin synthesis folded them into the multipliers. That
   bitstream gave wrong answers on the board for every vector (first one `F1F80FFAE2FBF5FE` instead
   of `0D9FEB28BFF2E318`), although the RTL passes in simulation. With the input held steady it still
   failed; with the weights kept as real registers it passed
   (`hw_20261130_v2/selftest_seq_register_weights.log`). The self-test now drives the parameter port
   from signals synthesis cannot predict (button S1 during the first 39 ms only, so it never writes in
   practice), exactly like the UART design keeps them. Whether the constant-folded netlist is a Gowin
   bug or a sim/synthesis difference was not proven (a post-synthesis simulation would tell).

**Simulation (Icarus Verilog 12.0)**, `bash fpga/scripts/run_all_tests.sh`:

| Test | Result |
|---|---|
| Network vs Python, 576 golden vectors, all 8 outputs + class, in 3 modes (PHASES 4/3, 2/2, 1/1) | 0 mismatches in every mode; latency 26 / 20 / 15 clocks |
| Parameter port: bias write, 2-way tie (lowest index wins), output-shift write | all OK |
| On-board self-test top (simulated) | `NetSilcon-6x4-8IO: PASS err=0x0000 n=0x240` |
| Live UART: 24 frames, 11-byte replies, then junk + half frame + resync | 0 mismatches, class byte correct, latency byte 26 on every frame |
| Model upload over UART: wrong CRC refused, greenhouse loaded, interrupted upload refused (timeout), motor reloaded | all 5 steps pass, 16 vectors bit-exact after each |
| Mutation test: 11 bugs put in on purpose (partial sum, latch, ReLU, rounding, register timing, operand register, weight slice, argmax tie, shift address, CRC check, bias byte order) | 11 / 11 caught |

**Simulation and open-source build** (before the board run):

**Open-source build** (yosys + nextpnr-himbaechel, `results/logs/build_opensource.log`; first version,
before the operand registers):

| Design | LUT4 | DFF | BSRAM | MULT9X9 |
|---|---|---|---|---|
| NetSilcon-6x4-8IO, UART + upload | 9,863 / 20,736 (47 %) | 4,501 (28 %) | 1 / 46 | 64 / 96 |
| NetSilcon-6x4-8IO, self-test | 4,484 (21 %) | 1,691 (10 %) | 8 / 46 | 64 / 96 |
| NetSilcon-6x4, UART + upload, same flow | 10,351 (49 %) | 3,346 (21 %) | 1 / 46 | 72 / 96 |

nextpnr's timing numbers for this device miss the multiplier paths (it reports 92 MHz for
NetSilcon-6x4, where Gowin EDA reported 29.1 MHz); the Gowin numbers above are the reference.
The open-source bitstreams were refused by Gowin's programmer, so the board runs used Gowin builds.

**Models** (synthetic data, int8 = the exact chip maths, 4,000 test samples never used in training):

| App | Kind | Int8 result | Float | CRC-16 |
|---|---|---|---|---|
| [`motor_diag`](models/motor_diag/) (built into the bitstream) | 8 classes | 99.85 % | 99.90 % | 612F |
| [`greenhouse`](models/greenhouse/) | 8 ON/OFF outputs | 90.96 % per output; all 8 right on 43.7 % of samples | 93.49 % | 57A7 |

The motor classes are cleanly separated by their synthetic rules, so that score says the pipeline
works, not that real motors are this easy. The greenhouse result shows the real limit of this shape:
8 independent decisions must pass through 6 hidden neurons. Outputs that need many conditions at
once (ALARM: 4 conditions, GROW_LIGHT: light and time window) lose most (71.8 % and 82.8 %).

---

## Quick start

### 1. Simulate (no board needed)
Python 3 with numpy, and Icarus Verilog.
```bash
bash fpga/scripts/run_all_tests.sh      # Python self-check, network, UART, upload, mutation test (~6 min)
```

### 2. Build and load on the Tang Nano 20K
**Gowin EDA (Education edition):** new project, device **GW2AR-LV18QN88C8/I7**; add `fpga/rtl/*.v`,
`fpga/board/ns_uart.v`, `fpga/board/ns_loader.v`, `fpga/board/tangnano20k_uart.v`,
`fpga/board/tangnano20k_uart.cst`, `fpga/board/tangnano20k.sdc`; top module `tangnano20k_uart`;
add `fpga/gen/` to the include path and copy `fpga/gen/*.mem` into the project folder. Synthesize,
Place & Route, check the timing report (27 MHz), then SRAM Program.

**Open-source flow:**
```bash
pip install yowasp-yosys yowasp-nextpnr-himbaechel-gowin apycula
bash fpga/scripts/build_opensource.sh uart       # -> fpga/build/uart/netsilcon8_uart.fs
openFPGALoader -b tangnano20k fpga/build/uart/netsilcon8_uart.fs
```
`build_opensource.sh selftest` builds the stand-alone self-test (LEDs + one UART line).

### 3. Talk to it from the PC
```bash
pip install pyserial
cd python/host
python netsilcon8_host.py COM7 --info
python netsilcon8_host.py COM7 --test                     # 576 vectors, bit-exact check
python netsilcon8_host.py COM7 --demo
python netsilcon8_host.py COM7 --values 10 24 3500 60 1.5 30 3 2
python netsilcon8_host.py COM7 --load ../../models/greenhouse/greenhouse.json --corrupt   # must be REFUSED
python netsilcon8_host.py COM7 --load ../../models/greenhouse/greenhouse.json
```
On the board this ran exactly as written (COM7 was the second FTDI port, `USB Serial Port (COM7)`).
Use `EMU` instead of `COM7` to run the same commands against a Python emulator of the chip
(clearly marked in the output; useful to try the tool without a board). Logs go to `results/logs/host/`.

### 4. Make your own model
Any job with up to 8 inputs and up to 8 outputs fits (unused inputs: send 0; unused outputs:
train them to stay low). Add an entry to `python/model/apps.py`, then:
```bash
cd python/model
python make_model.py <name>                  # trains, quantizes, writes models/<name>/<name>.json
python make_model.py motor_diag --builtin    # the built-in model also rewrites fpga/gen/
```

---

## Files

```
python/model/nn8.py           shape, bit-exact integer model, training, quantization (self-check: python nn8.py)
python/model/apps.py          motor_diag (8 classes) and greenhouse (8 ON/OFF) data rules and demos
python/model/make_model.py    train -> int8 -> models/<app>/<app>.json (+ fpga/gen/ for the built-in model)
python/host/netsilcon8_host.py  PC tool (serial or EMU)
fpga/rtl/nn_layer.v           one layer, any number of phases
fpga/rtl/netsilcon_top.v      5 layers, parameter registers, argmax
fpga/board/                   UART top, loader (273-byte image), self-test top, UART helpers, pins
fpga/tb/  fpga/scripts/       testbenches, run_all_tests.sh, mutation_test.sh, build_opensource.sh
docs/architecture.md  docs/protocol.md
```

## Status

- Done: Python model, Verilog, all simulation tests, open-source build, Gowin EDA build (32.3 MHz),
  board runs: both models bit-exact, CRC-protected upload, self-test PASS at full rate.
- Not done yet: power measurement.
- Models are trained on synthetic rules (written in `apps.py`), not on real sensor logs.
