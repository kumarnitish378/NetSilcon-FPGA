# NetSilcon-RV96: a small RISC-V controller + a 96-lane neural array

NetSilcon-64x6 has one fixed shape (16 → 64×6 → 16) and a hard-wired sequencer. NetSilcon-RV96 keeps
the same neuron maths but splits the chip in two:

- **NPU:** 96 int8 multiply-add lanes with **one operation, the tile**: "96 neurons read the same
  input vector, each with its own weights, and write their requantized outputs back".
- **Controller:** a **PicoRV32** RISC-V core (RV32I, no multiplier: it never does the maths) running
  firmware in C. It receives a model over the UART, puts the weights into the lanes' memories, and
  runs any network **as a list of tiles**.

So the network shape comes from the uploaded model, not from the bitstream. The same bitstream runs the
NetSilcon-64x6 models, the NetSilcon-LM-0 language model (the CPU does the embedding lookup, the
32-character context and the text loop) and a test model with 96- and 160-wide layers.

> **Status, measured on the Tang Nano 20K (10 Dec 2026):** one Gowin EDA bitstream, every model uploaded
> at run time over USB, every chip answer compared with the Python int8 model:
> the five NetSilcon-64x6 models on all **4,200 golden vectors, 0 mismatches**; the maze model **driving the
> simulated rover through 6 unseen mazes, all solved, 7,199 board decisions, 0 mismatches**; wide96
> (24 → 96 → 160 → 64 → 12) on 2,000 random vectors, 0 mismatches; the **LM-0 language model answering all
> 14 questions on the chip**, 360 characters, identical to Python; a damaged upload refused; 0 UART overruns.
> Gowin EDA: logic 52 %, BSRAM 35 / 46, DSP 24 / 24 (all 96 int8 multipliers), **Fmax 69.9 MHz** (the clock is
> 27 MHz). Before that: simulation (whole system 729 / 729 commands) and mutation tests (14 / 14 caught).
> Not measured: power (Gowin estimates 251 mW).

## The chip

```
 UART ──► 64-byte FIFO ──► PicoRV32 (RV32I) ──── bus ────┬── RAM 16 KB (firmware, data, stack)
                                                          ├── NPU registers (tile, start, busy, clock, argmax)
                                                          ├── act RAM 2 KB  (inputs, layer outputs)
                                                          └── weight RAM write (24 block RAMs)
 NPU: weight RAM 24 × (512 × 32 bit) ──► 96 lanes: acc += x · w  (one input byte broadcast per clock)
      └─► 96 sums → shift chain → ONE shared requantizer (ReLU, round, shift, clamp) → act RAM
```

| | NetSilcon-64x6 | NetSilcon-RV96 |
|---|---|---|
| MAC lanes | 64 | **96** |
| Network shape | fixed 16 → 64×6 → 16 | from the model: any int8 MLP that fits 512 weight words per lane: up to 510 inputs per neuron, layers up to 512 wide, up to 16 layers |
| Sequencer | hard-wired | RISC-V firmware issuing tiles |
| Models it runs | 64x6 models | 64x6 models, LM-0 language model, wider/tiled networks |
| Rover model, one inference | 447 clocks (16.6 µs) | 1,622 clocks (60 µs), on the board |
| Language model, one character | 510 clocks (LM-0's own chip) | 2,197 clocks (81 µs) on average, on the board, 14 questions |

The price of the flexibility is speed: the firmware needs about 110 clocks to issue each tile, and
the NPU does not overlap one tile's output with the next tile's input. Both are faster than the
UART (one byte takes 2,340 clocks), so it does not matter for the tests here.

### The tile (`fpga/rtl/rv96_npu.v`)

```
for lane j in 0..95:   acc_j = bias_j + Σ_{i < n_in} x[x_addr + i] · w[w_base + 2 + i][j]      (24-bit)
for k < n_out:         act[y_addr + k] = requant(acc_k, shift, relu)
bias_j = signed(w[w_base + 1][j]) · 256 + w[w_base][j]
requant: ReLU (optional), (acc + 2^(s-1)) >> s, clamp 0..127 (ReLU) or −128..127
```

A tile takes `(n_in + 4) + (n_out + 3)` clocks. The drain also keeps the **argmax** of the outputs, so
the language model picks its next character with one register read. A layer wider than 96 is split into
tiles of 96 outputs; the layer list, tile bases and ping-pong buffers are the firmware's job.

### Memory map (`fpga/rtl/rv96_soc.v`)

| Address | What |
|---|---|
| `0x0000_0000` | RAM 16 KB (4 byte-wide block RAMs, preloaded with the firmware) |
| `0x1000_0000` | NPU: `+0` W_BASE, `+4` N_IN, `+8` X_ADDR, `+C` Y_ADDR, `+10` N_OUT, `+14` CTRL (shift, relu, keep, no_drain), `+18` start / busy, `+1C` clock counter, `+20` argmax |
| `0x1100_0000` | act RAM, one byte per word (2048) |
| `0x1200_0000` | weight RAM write, word index {bank, address} (24 × 512) |
| `0x1300_0000` | SDRAM port (`fpga/rtl/rv96_sdport.v`): 8-word burst buffers, burst read/write, and the copy engine (SDRAM rows → weight RAM) |
| `0x2000_0000` | UART: `+0` receive (64-byte FIFO), `+4` send, `+8` status + overrun counter, `+C` LEDs |

### UART protocol (115200 8N1, `firmware/main.c`)

| Command | Reply |
|---|---|
| `Q` | `q` valid, kind, layers, lanes, words, CRC-32, overruns, version, chk |
| `L` + model stream | `l` status (0 ok, 1 CRC mismatch, 2 bad header, 3 stream stopped), CRC-32, words, chk |
| `I` + inputs | `i` outputs, clocks, chk |
| `R` | `r` (language model: blank context) |
| `S` n[4] | `s` CRC-32 of the first n bytes of the SDRAM, chk (upload check, version 2) |
| `G` n + n symbol ids | `g` generated ids, `FF`, count, clocks, chk |
| on error | `e` code (1 no model, 2 wrong kind, 3 input stopped, 4 bad symbol) |

The model stream (`python/rv96.py`): header (layer sizes, shifts, ReLU flags), the embedding table for a
language model, then each layer as rows (bias low bytes, bias high bytes, then one row per input),
ending with a CRC-32. The firmware writes the rows straight into the lanes' memories while they arrive;
if the CRC does not match, the model stays invalid and inference is refused.

## Results

### On the board (`results/results_board.txt`, log `results/logs/20261210_001621_board_all.log`)

| Check | Result |
|---|---|
| Gowin EDA (`docs/gowin_reports/`) | logic 10,635 / 20,736 (52 %), registers 6,969 (45 %), BSRAM 35 / 46, DSP 24 / 24, Fmax 69.9 MHz, no negative slack |
| Five 64x6 models (rover, maze, pump_health, synthetic, stress) | each uploaded in 2.04 s, CRC matched; 4,200 / 4,200 golden vectors identical; 1,622 clocks = 60.1 µs per inference |
| Maze model drives the rover (hardware in the loop) | 6 unseen mazes (4×4 and 6×6), 6 solved, 0 crashes, identical to Python 6 / 6, 7,199 decisions, 0 mismatches |
| wide96, tiled layers | 2,000 random vectors, 0 mismatches, 1,279 clocks = 47.4 µs |
| LM-0 language model | 14 / 14 answers identical to Python (360 characters), 2,197 clocks = 81 µs per character on average |
| Example script (`python/example_run_model.py COM7`) | upload 0.06 s, chip `[-20, 14, 14, -12]` = Python, 559 clocks |
| Damaged upload | refused (status 1), inference refused |

### Simulation and synthesis

| Check | Result |
|---|---|
| Python tile emulator vs reference maths | rover, maze, pump_health, synthetic, stress: all 64x6 golden vectors (4,200), LM-0 200 contexts, wide96 200 vectors: 0 mismatches |
| NPU alone (`fpga/tb/tb_npu.v`) | 300 random tiles (addresses wrapping, n_in 1–510, every shift), 14,710 bytes, 0 mismatches, clock count exact |
| Whole system, full (`run_soc_sim.sh 100 full`) | **729 / 729** commands: all five 64x6 models × 100 golden vectors, wide96, the example network, and the 14 LM-0 board-test questions (360 characters) identical to Python |
| Whole system (`fpga/scripts/run_soc_sim.sh 30`) | 104 / 104 commands correct; bytes sent 5× faster than the real UART, FIFO peak 7 of 64, 0 overruns |
| Mutation test (`fpga/scripts/mutation_test.py`) | 14 / 14 caught (9 in the NPU, 2 in the bus/UART, 3 in the firmware) |
| Open-source synthesis (`fpga/scripts/build_opensource.sh`) | LUT4 12,108 (58 %), DFF 7,357 (47 %), BSRAM 33 / 46, MULT9X9 96 / 96; nextpnr 112 MHz (estimate) |
| Firmware | 4.8 KB code + data, clang RV32I, no multiply or divide anywhere |
| Example network 8 → 32 → 4 (`python/example_run_model.py`) | 30 vectors bit-exact in the whole-system test, 559 clocks (21 µs) per inference |

Details: `results/results_sim.txt`.

## Run it

```bash
python3 python/rv96.py                          # Python reference: tiles vs maths, all models
bash firmware/build.sh                          # clang RV32I -> fpga/fw/fw_b0..3.mem
bash fpga/scripts/run_soc_sim.sh 30             # whole system in Verilator (about 3 minutes)
bash fpga/scripts/run_soc_sim.sh 100 full       # all five 64x6 models, 14 LM-0 questions (about 4 minutes)
python3 fpga/scripts/make_npu_tb.py && (cd fpga/tb && iverilog -g2012 -o npu ../rtl/rv96_npu.v tb_npu.v && vvp npu)
python3 fpga/scripts/mutation_test.py           # 14 deliberate bugs (about 30 minutes)
bash fpga/scripts/build_opensource.sh           # yosys + nextpnr estimate, fpga/build/rv96.fs
python3 python/fake_board.py                    # host tool against a software board
python3 python/example_run_model.py FAKE        # smallest example: your own 8 -> 32 -> 4 network
```

On the board (Windows, Gowin EDA): `fpga\scripts\run_board_test.bat COM7` builds with
`fpga/scripts/gowin_rv96.tcl` (the four `fw_b*.mem` files must sit next to the Gowin project, the
script copies them), programs the Tang Nano 20K and runs `python/rv96_host.py COM7 all`: the five
64x6 models on all their golden vectors, the maze model driving the simulated rover through unseen
mazes, the 96-lane model, and the 14-question LM-0 chat.

## Limits

- The rovers are simulated (hardware in the loop); no real rover yet. Power is not measured.
- Stream version 1: 512 weight words per lane, a model's tiles together need at most 512 rows
  (`(n_in + 2)` per tile); the rover model uses 414, LM-0 456. Version 2 (weights in the SDRAM) removes this
  limit: up to 8 MB of weight rows, layers up to 1024 wide.
- Activations and weights int8, sums 24-bit, one shift per layer: the same maths as 64x6 and LM-0.
- The CPU only controls. There is no overlap between tiles, so small layers spend more time in the
  firmware than in the lanes.
- Uses every multiplier of the GW2AR-18; a bigger FPGA would be needed for more lanes.

## SDRAM (step 1, `sdram/`)

The Tang Nano 20K's built-in 8 MB SDRAM works with our own controller. On the board:
0 wrong words over 5 full passes of all 8 MB, 53.6 MB/s write and 57.2 MB/s read at 27 MHz,
5 % of the logic. See `sdram/README.md`.

## Weights from the SDRAM (step 2): millions of parameters

**On the board (10 Dec 2026, `results/logs/20261210_224248_board_stream.log`):** a 1024 → 1024 → 1024 → 256
network, **2,361,600 parameters** (2.36 MB of weight rows in the SDRAM), answers **100 / 100 random vectors
identical to Python**, **41.7 ms per inference** at 27 MHz (1,126,564 clocks), i.e. 56.6 M weights per second.
LM-0 run the same way (from the SDRAM) gives 14 / 14 answers identical to Python. The old mode is unchanged:
the full version-1 test passes on the same bitstream (`results/logs/20261210_224656_board_all.log`).

How it works:

- **Model stream version 2** (`python/rv96.py`, kinds 2 MLP and 3 LM): the same header, then an SDRAM image.
  For every layer, every tile of 96 outputs and every **chunk of up to 510 inputs**: 2 bias rows and one row
  per input, 96 bytes each. The firmware writes it to the SDRAM as it arrives (32-byte bursts) and checks the
  CRC-32. `S` reads the SDRAM back for a second check.
- **Copy engine** (`fpga/rtl/rv96_sdport.v`): moves a chunk's rows from the SDRAM into weight rows 0.. of the
  lanes. One row is 3 bursts; word k of a row goes to weight bank k.
- **Long layers**: layers may now have up to 1024 inputs and outputs (the act RAM holds two buffers of 1024).
  A layer with more than 510 inputs runs as several chunks. Two new NPU bits do this without losing precision:
  `no_drain` ends a tile with the 24-bit sums kept, and `keep` makes the next tile add to them instead of
  clearing them. The sums are cleared through the flip-flops' reset, so this added no adder logic.
- The firmware for a model: per chunk, copy the rows, run the tile, repeat (`run_net2()` in `firmware/main.c`).

| | Value |
|---|---|
| Largest model tested on the board | 2,361,600 parameters (8 MB holds about 8 M) |
| Speed | 43.8 clocks per weight row of 96 weights: the SDRAM copy is the limit, not the lanes |
| Upload over the 115200 baud link | 11.3 KB/s: 214 s for 2.4 MB |
| Gowin | logic 8,859 / 20,736 (43 %), registers 7,277, BSRAM 35 / 46, DSP 24 / 24, Fmax **70.5 MHz** (needs 27), power estimate 259.5 mW |
| Simulation | `run_soc_sim.sh`: 54 / 54 replies, including a 168 k parameter model with 2-chunk layers and LM-0 from the SDRAM model; 0 SDRAM timing violations. Mutation test 21 / 21 caught (7 new mutants for step 2) |

Honest notes:

- The first build did not route (Gowin "DesRoute failed", `docs/gowin_reports/rv96_stream_gw_sh_default_route_FAIL.log`).
  `set_option -place_option 1` routes; it is in `fpga/scripts/gowin_rv96.tcl`.
- Weight RAM writes are now accepted while a tile runs (the copy engine needs that). The firmware never writes
  rows the running tile reads; the hardware does not check it.
- The test model has random weights: it proves the hardware path, not a useful network. LM-1 (a trained
  1.6 M parameter language model) is next.
- Faster next: overlapping SDRAM bursts across banks (about 2× by estimate), and a faster serial link for uploads.

## A pretrained open-source transformer (12 Dec 2026)

stories260K, Karpathy's llama2.c Llama model (MIT, 260,032 parameters, trained on TinyStories), runs on
the chip: matrices on the lanes, RMSNorm / RoPE / attention / softmax / SiLU in the firmware
(`firmware/llama.c`), weights and key/value cache in the SDRAM. On the board 4 / 4 stories of 120 tokens
were identical to Python, token for token, at 1.2 tokens per second. CPU RAM is now 32 KB; the CPU stays
RV32I (an RV32IM build failed on the board). Details: `../NetSilcon-Llama/README.md`.


### Attention on the lanes (firmware v3, 13 Dec 2026)

Attention, RoPE and the SiLU gate now run on the 96 lanes too (`firmware/llama.c`, reference
`NetSilcon-Llama/python/l2c_lane.py`). Scores: positions on the lanes, q as the 8 inputs, the transposed
K cache as weights. Values: two tiles (probability hi / lo bytes) over the V cache, copied with a new
one-burst-per-row mode of the copy engine (`SD_COPY` bit 26, `rv96_sdport.v`). Softmax on the CPU is
table look-ups and adds only. PicoRV32 barrel shifter on. Board: 4 / 4 stories identical to Python,
**18.7 tokens/s** (was 1.2), 248-token runs 14.2 tokens/s; Gowin: logic 44 %, BSRAM 43 / 46, DSP 24 / 24,
Fmax 74.8 MHz (`docs/gowin_reports/rv96_llama_lanes*`). Log: `results/logs/20261213_004115_board_llama_lanes.log`.

## Layout

```
python/          rv96.py (reference, tile emulator, model stream), protocol.py, rv96_host.py, fake_board.py,
                 example_run_model.py (build, upload and run your own network)
firmware/        main.c, start.S, link.ld, build.sh
fpga/rtl/        rv96_npu.v (96 lanes, tile sequencer, requantizer, memories), rv96_soc.v (bus, RAM, UART FIFO)
fpga/board/      tangnano20k_rv96.v, .cst, .sdc, ns_uart.v
fpga/tb/         tb_npu.v, tb_soc.v (+ generated stimulus)
fpga/scripts/    run_soc_sim.sh, make_npu_tb.py, make_soc_tb.py, check_soc.py, mutation_test.py,
                 build_opensource.sh, gowin_rv96.tcl, run_board_test.bat
fpga/third_party/picorv32/   PicoRV32 by Claire Xenia Wolf (ISC license, see COPYING), unmodified
results/         results_board.txt, results_sim.txt, logs/
sdram/           SDRAM step 1: rtl/ (controller, test top), tb/ (SDRAM model, test bench), scripts/, python/, results/
docs/gowin_reports/  Gowin EDA resource report, timing + power summary, build log
```
