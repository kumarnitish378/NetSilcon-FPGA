# NetSilcon-Llama: a pretrained open-source transformer on NetSilcon-RV96

**stories260K**, a small Llama-architecture language model by Andrej Karpathy (llama2.c / tinyllamas,
MIT license), trained on TinyStories, runs on a Sipeed Tang Nano 20K: the matrices on the 96 int8 lanes
of NetSilcon-RV96 (including attention, RoPE and the SiLU gate since firmware v3), the rest in its
RISC-V firmware, the weights and the key/value cache in the board's 8 MB SDRAM.

> **On the board (13 Dec 2026, firmware v3, `results/logs/20261213_004115_board_llama_lanes.log`):
> 4 stories of 120 tokens, every token identical to the Python reference, 18.7 tokens per second at
> 27 MHz** (1.45 M clocks per token over positions 0 to 124). 248-token runs (positions up to 247):
> 14.2 tokens/s. Firmware v2 (attention in software, 12 Dec) ran 1.2 tokens/s.

```
Once upon a time, there was a little girl named Lily. She loved to play with her toys and explook to her
mommy. One day, she went to the park to play with her toys. She saw a big box with a big box. ...
```

## The model

| | stories260K |
|---|---|
| Architecture | Llama (RMSNorm, RoPE, grouped-query attention, SwiGLU), shared classifier |
| Sizes | dim 64, hidden 172, 5 layers, 8 heads, 4 key/value heads, vocab 512 (BPE), seq_len 512 |
| Parameters | 260,032 |
| Files | `stories260K.bin` (1,056,540 B, SHA-256 b0a507e7…2696), `tok512.bin` (6,227 B, SHA-256 037cb335…c312) from huggingface.co/karpathy/tinyllamas, not in this repo: put them in `models/` |

## How it runs on the chip

| Part | Where |
|---|---|
| q|k|v, wo, w1|w3, w2, classifier (int8, power-of-two scales) | 96 lanes, weight rows copied from the SDRAM tile by tile |
| RoPE: one rotation tile per position (int8 cos / sin) | 96 lanes |
| Attention scores: positions on the lanes, the 8 q values as inputs, the transposed K cache as weights | 96 lanes |
| Weighted values: probabilities as inputs (hi and lo byte, two tiles), the V cache as weights | 96 lanes |
| SiLU gate: a diagonal tile (row i, lane i = silu(h1[i])), inputs h3 | 96 lanes |
| RMSNorm (integer square root, 7-bit division), softmax (max, exp table, log table, probability table: no multiply, no divide), residual adds, argmax | RISC-V firmware `NetSilcon-RV96/firmware/llama.c` |
| Weights (408 KB image), RoPE tiles (2.4 MB, made by the firmware at load), K and V caches | 8 MB SDRAM |
| Tokenizer | the PC (the chip takes and returns token ids) |

The chip context is 256 positions. The model stream (version 3, kind 4) is built by `python/l2c_rv96.py`;
the bit-exact reference is `python/l2c_lane.py` (`LaneRopeModel`, firmware v3; `l2c_int8.py` was the
reference of firmware v2). Host test: `NetSilcon-RV96/python/rv96_host.py COM7 llama`.

## Steps and results

1. `python/l2c.py`, float32 forward pass following run.c: the greedy story for "Once upon a time" matches
   the sample in the model's readme word for word.
2. `python/l2c_int8.py`, integer version: 86 % teacher-forced next-token agreement with float
   (`python/diag.py`), stories stay as fluent (`results/int8_vs_float.txt`).
3. Simulation (Verilator, whole system with the SDRAM model): `run_soc_sim.sh 2 llama`, upload + token
   generation identical to Python, 0 SDRAM timing violations.
4. Board: 4 / 4 stories identical to Python for all 120 generated tokens (firmware v2, 1.2 tokens/s).
5. Attention on the lanes (`python/l2c_lane.py`, `python/eval_lane.py`): score shift and normalisation
   step chosen by next-token agreement with float (`results/lane_attention_agreement.txt`): 84.45 % with
   attention and RoPE on the lanes, 84.36 % for firmware v2. Simulation: 110 tokens identical to Python,
   main regression 42 / 42. Board: 4 / 4 stories and 2 / 2 own prompts (200 tokens) identical, older models
   (2.36 M stream, LM-0 from the SDRAM) still pass.

## What went wrong on the way (kept as logs)

- **RV32IM failed on the board.** The first chip build added PicoRV32's multiply / divide unit
  (`ENABLE_MUL`, `ENABLE_DIV`). The same firmware was exact in simulation, but on the board every story was
  `<unk>`. A debug command dumped intermediate values: embedding, norm, q|k|v, attention and wo were all
  identical to Python; the residual add `x += o << 7` was wrong for 7 of 64 elements, each by exactly
  0xE0000000. RAM march tests, 20,000 hardware multiply / divide checks and stress runs of the copy engine,
  NPU and SDRAM all came out clean (`results/logs/20261212_01*`). Building without the multiply / divide unit
  (RV32I, multiply and divide in software, `firmware/softmul.c`) made every value match
  (`20261212_082136_rv32i_debug_all_match.log`). The exact cause inside the RV32IM build is not known.
- The test bench started an upload before the simulated SDRAM finished its power-up wait; the host always
  sends an info command first, and so does the test now.

## Speed, honestly

Firmware v3: 18.7 tokens/s (120-token stories), 14.2 tokens/s (248 tokens). Simulation profile of the first
tokens before the last changes showed RMSNorm (64 software divisions per norm), RoPE and the SiLU gate (software
multiplies) costing more than attention; v3 moved RoPE and the gate onto the lanes, made the norm's division
a 7-bit loop (same result) and turned on PicoRV32's barrel shifter. Still on the CPU: the norm (squares and
division), the softmax loops (grow with the position), residual adds.
Firmware v2 (12 Dec): 1.2 tokens per second, attention in software with software multiply. A note from
that time: the matrices took about 0.16 M clocks per token.

## Limits

- 256 positions of context on the chip (the model allows 512).
- Greedy decoding only (no temperature sampling).
- Larger tinyllamas (stories15M) do not fit: 15 MB of int8 weights against 8 MB of SDRAM.
