# NetSilcon-Llama: pretrained open-source transformers on NetSilcon-RV96 (work in progress)

Goal: run small pretrained llama2.c models (Andrej Karpathy's tinyllamas, MIT license) on the Tang Nano 20K
with NetSilcon-RV96: the matrices on the 96 lanes, the rest (RMSNorm, RoPE, attention, softmax, SiLU) in
the RISC-V firmware, weights in the 8 MB SDRAM.

First model: **stories260K** (dim 64, hidden 172, 5 layers, 8 heads, 4 KV heads, vocab 512, seq_len 512,
260,032 parameters), trained on TinyStories. Files from huggingface.co/karpathy/tinyllamas (stories260K/):
`stories260K.bin` SHA-256 b0a507e7…2696 (1,056,540 B), `tok512.bin` SHA-256 037cb335…c312 (6,227 B).
They are not in this repo; put them in `models/`.

## Status (12 Dec 2026)

- `python/l2c.py`: reads the llama2.c model and tokenizer, float32 forward pass following run.c.
  Greedy output for "Once upon a time" matches the sample in the model's readme word for word.
- `python/l2c_int8.py`: integer version split the way the chip runs it (int8 matrices with power-of-two
  scales; integer RMSNorm, Q14 RoPE tables, 256-entry exp table for softmax, SiLU table). No sum leaves 24 bits.
- `python/diag.py`: teacher-forced next-token agreement int8 vs float on 8 float stories: 86 % after tuning
  the output exponents {qkv 3, att 6, wo 5, w13 4, gate 4, w2 4, cls 2}.
- Text: the int8 stories stay as fluent as the float ones (they take a different path after some tokens, with
  a few more slips such as "picturess"). Examples in `results/int8_vs_float.txt`.

Next: firmware for the transformer pieces, simulation, board.
