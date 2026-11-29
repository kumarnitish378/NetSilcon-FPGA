# NetSilcon-NF4x4: a rewirable neuron fabric

**Like an FPGA, but its blocks are neurons.** 16 neuron blocks and programmable routing.
One upload sets both the **architecture** (how the blocks are wired) and the **model**
(weights), at run time, over UART. No new bitstream, no Gowin rebuild.

```
          sources: 16 block outputs + 4 input groups
        ┌──────────────────────────────────────────────┐
 x0..15 │  NB0  NB1  NB2  NB3     each NB = 4 int8 neurons
 ──────►│  NB4  NB5  NB6  NB7     + weight RAM (2 banks)
        │  NB8  NB9  NB10 NB11    + its own copy of the sources
        │  NB12 NB13 NB14 NB15    picks up to 8 source groups (32 inputs)
        └──────────────────────────────────────────────┘──► y0..15 (4 output groups)
                 waves 0..7: blocks of a wave run in parallel
```

> **Status, measured (29 Nov 2026):** one Verilog build runs 8 different networks bit-exact
> against Python (3,088 vectors, 0 mismatches). That includes your three trained NetSilcon-6x4
> models, which match their own 576 golden vectors each. The upload path over the real UART top
> matches too (212/212 checks), and mutation tests catch 10/10. Open-source synthesis: LUT4 67 %,
> BSRAM 32/46, MULT9X9 64/96, timing passes at 27 MHz.
> **On the board (30 Nov 2026):** Gowin EDA build (logic 47 %, registers 40 %, BSRAM 32/46, DSP 16/24,
> Fmax **43.12 MHz**, needs 27), and `nf_host.py testall` on the Tang Nano 20K: **8 / 8 networks
> bit-exact on one bitstream**, 2,728 vectors, 0 mismatches, upload 214–215 ms each, latency 60–158
> clocks (`results/logs/hw_testall_20261130_001026.log`). Gowin needed one fix first: see
> `docs/gowin_reports/README.md` (59 → 32 BSRAM). **Not done yet:** power measurement.

## The idea

| | NetSilcon-6x4 / 64x6 | **NetSilcon-NF4x4** |
|---|---|---|
| Network shape | fixed in the hardware | **set by the uploaded image** |
| Change the model | upload weights | upload weights |
| Change the architecture | new Verilog + new bitstream | **upload a new image (2,312 bytes, ~0.2 s at 115200 baud, computed)** |
| Layer types | dense chain only | chains, skip connections, several heads, **recurrence** |

### Neuron block (the "CLB")
- 4 neurons = 4 int8 × int8 MAC lanes, 24-bit accumulators.
- Weight RAM: 34 words × 4 lanes per bank, 2 banks (the loader writes the inactive one).
- Up to **8 source groups** of 4 values, so a neuron can have up to **32 inputs**. A source is any
  block's output (0..15), one of the 4 input groups (16..19) or zero (31).
- Config per block: enable, wave (0..7), number of sources, ReLU, shift (0..23), 8 source ids.

### Routing (the "interconnect")
- A block in **wave w** reads the values **committed** at the end of wave w-1. All blocks of one
  wave start together and their outputs are committed together.
- If a block reads a block of the same or a later wave, it gets that block's value **from the
  previous inference**. That is how recurrent networks and feedback work. States stay between
  inferences until `C7` (clear) or a new upload.
- **Routing through memory:** every block keeps its own copy of all source groups in a small
  block RAM and reads its inputs **by address** (address = source id). The fabric writes new
  outputs into all copies at once. A first version used an 84-way input multiplexer per block
  (about 1,900 LUTs each, measured with yosys) and needed 159 % of the FPGA's LUTs.
  Routing through memory cut that to about 470 LUTs per block. This is the same lesson as in real
  FPGAs: the wiring costs more than the logic.
- **One shared requantizer:** blocks hand their raw 24-bit sums to the fabric. A single
  requantizer turns them into int8 outputs while the wave is committed (1 sum per clock).

### Neuron maths
Identical to all NetSilcon engines: `acc = bias16 + Σ x·w` (int8, 24-bit), ReLU, then
`(acc + 2^(s-1)) >>> s`, then clamp 0..127 (ReLU blocks) or −128..127. The Python reference is
`python/model/nf44.py` (self-check against an independent slow model).

## Results

### One build, eight networks (`results/logs/sim_*.log`)

| Network | What it shows | Blocks | Waves | Vectors | Latency |
|---|---|---|---|---|---|
| motor_fault (built-in) | trained 6x4 model, power-up | 9 | 5 | 576 + 100 | 133 clocks = 4.9 µs |
| irrigation | trained 6x4 model, uploaded | 9 | 5 | 576 | 133 clocks |
| rover | trained 6x4 model, uploaded | 9 | 5 | 576 | 133 clocks |
| deep8 | 8 layers deep (all 8 waves) | 8 | 8 | 200 | 158 clocks |
| wide32 | a block with 32 inputs (8 sources) | 12 | 3 | 200 | 147 clocks |
| skip | skip connections and 2 output heads | 7 | 3 | 200 + 60 | 119 clocks |
| rnn | recurrent, H from [inputs, previous H] | 3 | 2 | 200 + 200 after clear | 60 clocks |
| rnn3 | feedback from the output layer into the middle layer | 4 | 3 | 100 + 100 after clear | 75 clocks |

All vectors are bit-exact against `nf44.py`. The 6x4 models are also bit-exact against the
NetSilcon-6x4 golden vectors. A corrupted upload (wrong CRC) is refused, and the running
network keeps answering correctly.

On the dedicated NetSilcon-6x4 engine, the same 6x4 model takes 15 clocks. The fabric takes
133 clocks (about 9× slower), because blocks stream one input per clock and each wave is committed
through one requantizer. That is the price of the flexibility.

### Resources (yosys + nextpnr, GW2AR-18, `results/logs/resources_opensource_*.txt`)

| | Used | Notes |
|---|---|---|
| LUT4 | 13,950 / 20,736 (67 %) | first version with per-block multiplexers: 159 %, did not fit |
| ALU | 2,492 / 15,552 (16 %) | 64 accumulators + requantizer |
| DFF | 6,437 / 15,552 (41 %) | |
| BSRAM | 32 / 46 | 16 weight RAMs + 16 source-group copies |
| RAM16SDP4 | 230 / 648 | configuration banks |
| MULT9X9 | 64 / 96 | 64 MAC lanes |
| Timing | 85.8 MHz max, PASS at 27 MHz | nextpnr estimate; Gowin EDA: 43.12 MHz (`docs/gowin_reports/`) |

The open-source bitstream `fpga/build/nf44.fs` is refused by Gowin's programmer; the board run used a Gowin EDA build.

## Run it

All commands from inside `NetSilcon-Models/NetSilcon-NF4x4` (WSL Ubuntu for the simulation).

```bash
python3 python/model/nf44.py          # self-check of the reference model
python3 python/model/make_nets.py     # build + check the 8 networks -> models/<name>/<name>.json
python3 python/model/make_gen.py      # RAM/config init + testbench files -> fpga/gen/
bash fpga/scripts/run_sim.sh          # tb_fabric (8 networks, one build) + tb_top (UART), ~1 min
bash fpga/scripts/mutation_test.sh    # 10 mutants, ~30 s
bash fpga/scripts/build_opensource.sh # yosys + nextpnr + gowin_pack -> fpga/build/nf44.fs
```

### Your own network

Describe it as layers with sources and call the compiler:

```python
import nf44
net = dict(name="mine", inputs=8, outputs=["out"], layers=[
    dict(name="h",   n=12, src=["in", "prev:h"], W=..., b=..., shift=7, relu=True),   # recurrent
    dict(name="out", n=4,  src=["h", "in"],      W=..., b=..., shift=8, relu=False),  # skip from inputs
])
fabric, placement = nf44.compile_net(net)   # wiring + waves + weights
open("mine.img", "wb").write(fabric.image())
```

Limits: 16 blocks (64 neurons), ≤ 32 inputs per neuron (8 source groups), ≤ 8 waves deep,
16 inputs, 16 outputs.

### On the board

1. Build in Gowin EDA (below) and program the Tang Nano 20K. The built-in network is motor_fault.
2. `python python/host/nf_host.py --port COM5 testall` uploads all 8 networks one after another
   and checks every vector. Expected: `RESULT hardware: 8/8 networks bit-exact on one bitstream`.
   Logs go to `results/logs/hw_*.log` and `.csv`, including upload time and latency.
3. Protocol (115200 8N1): `A5 x0..x15` → `5A y0..y15 lat_lo lat_hi`; `C3` + 2,308-byte image +
   CRC-32 (LE) → `3C status crc32`; `C5` → `5C crc32 source`; `C7` → `7C` (clear states).

### Gowin EDA build

1. New project, device **GW2AR-LV18QN88C8/I7** (for example `C:\fpga\gowin\nf44`).
2. Add files from `fpga\`: `rtl\nf_requant.v`, `rtl\nf_block.v`, `rtl\nf_fabric.v`,
   `board\nf_loader.v`, `board\ns_uart.v`, `board\tangnano20k_nf.v`, `board\tangnano20k_nf.cst`,
   `board\tangnano20k.sdc`.
3. Set the top module to `tangnano20k_nf`. Add `fpga\gen` to the include path (`nf_builtin_cfg.vh`,
   `nf_builtin_crc.vh`) and make the `wmem_*.mem` files visible, as for NetSilcon-64x6.
4. Check **BSRAM = 32** (16 weight RAMs + 16 source-group copies) and that timing passes at 27 MHz.

## Layout

```
python/model/   nf44.py (reference + compiler), make_nets.py, make_gen.py
python/host/    nf_host.py (upload, test, logs)
models/<name>/  <name>.json: image (hex), CRC-32, placement, golden vectors
fpga/rtl/       nf_block.v, nf_fabric.v, nf_requant.v
fpga/board/     tangnano20k_nf.v, nf_loader.v, ns_uart.v, .cst, .sdc
fpga/tb/        tb_fabric.v, tb_top.v
fpga/gen/       generated init files and test data
fpga/scripts/   run_sim.sh, mutation_test.sh, build_opensource.sh
results/logs/   simulation, mutation, resource logs
```

## Next steps
- Power measured with a USB meter (the board run is done: 8/8 networks bit-exact).
- Mixed block types: logic-gate blocks (from NetSilcon-6x4-LGNs) next to MAC blocks.
- Change-driven commits: write a block's output only when it changed, and skip blocks whose sources did not change.
- A small "place and route" in the compiler that packs layers into fewer waves.

License: Apache-2.0, see the root [LICENSE](../../LICENSE).
