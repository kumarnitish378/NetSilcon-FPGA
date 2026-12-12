# NetSilcon-Llama: a pretrained open-source transformer on NetSilcon-RV96

**stories260K**, a small Llama-architecture language model by Andrej Karpathy (llama2.c / tinyllamas,
MIT license), trained on TinyStories, runs on a Sipeed Tang Nano 20K: the matrices on the 96 int8 lanes
of NetSilcon-RV96, the rest of the transformer in its RISC-V firmware, the weights and the key/value
cache in the board's 8 MB SDRAM.

> **On the board (12 Dec 2026, `results/logs/20261212_083002_board_llama.log`): 4 stories of 120 tokens,
> every token identical to the Python int8 reference, 1.2 tokens per second at 27 MHz**
> (22.6 M clocks per token on average over positions 0 to 125).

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
| RMSNorm (integer square root), RoPE (Q14 tables), attention scores, softmax (exp table), weighted values, SiLU gate (table), residual adds, argmax | RISC-V firmware `NetSilcon-RV96/firmware/llama.c`, 32-bit integers |
| Weights (408 KB image), RoPE table, key/value cache (2 bursts per layer and position) | 8 MB SDRAM |
| Tokenizer | the PC (the chip takes and returns token ids) |

The chip context is 256 positions. The model stream (version 3, kind 4) is built by `python/l2c_rv96.py`;
the bit-exact reference is `python/l2c_int8.py`. Host test: `NetSilcon-RV96/python/rv96_host.py COM7 llama`.

## Steps and results

1. `python/l2c.py`, float32 forward pass following run.c: the greedy story for "Once upon a time" matches
   the sample in the model's readme word for word.
2. `python/l2c_int8.py`, integer version: 86 % teacher-forced next-token agreement with float
   (`python/diag.py`), stories stay as fluent (`results/int8_vs_float.txt`).
3. Simulation (Verilator, whole system with the SDRAM model): `run_soc_sim.sh 2 llama`, upload + token
   generation identical to Python, 0 SDRAM timing violations.
4. Board: 4 / 4 stories identical to Python for all 120 generated tokens.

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

1.2 tokens per second. The lanes are not the limit: the five layers' matrices take about 0.16 M clocks per
token. Almost all the time is the firmware's attention over the key/value cache with software multiply
(about 22 M clocks per token on average, more as the story grows). Moving the attention dot products to
the lanes, or a table multiply in the firmware, are the next speed-ups.

## Limits

- 256 positions of context on the chip (the model allows 512).
- Greedy decoding only (no temperature sampling).
- Larger tinyllamas (stories15M) do not fit: 15 MB of int8 weights against 8 MB of SDRAM.
