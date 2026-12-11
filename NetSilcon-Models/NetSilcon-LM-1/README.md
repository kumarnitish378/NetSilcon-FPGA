# NetSilcon-LM-1

**A 1.6 million parameter character-level language model, running on NetSilcon-RV96 with its
weights in the Tang Nano 20K's 8 MB SDRAM.** It is LM-0 made about 58 times bigger and trained on the
same pump dialogue corpus, so the two can be compared directly.

```
q: what can you do?
a: ask me about pressure, flow, tank and faults.
q: who are you?
a: i am netsilcon, the pump brain.
```

> **On the board (11 Dec 2026, `results/logs/20261211_073519_board_lm1.log`):** upload 1.73 MB in 150 s,
> SDRAM read-back CRC OK, **14 / 14 demo answers and 104 / 104 graded answers identical to the Python int8
> model**, **30.2 ms per character** (814,896 clocks at 27 MHz), about 1 s per answer.

## The model

| | LM-0 | LM-1 |
|---|---|---|
| Context | 32 characters | 32 characters |
| Embedding | 8 values per symbol | 16 values per symbol |
| Network | 256 → 64 → 64 → 64 → 42 | 512 → 1024 → 1024 → 42 |
| Parameters | 27,834 | **1,618,634** (672 embedding + 1,617,962 weights and biases) |
| Where the weights live | the lanes' block RAM | the 8 MB SDRAM (1.69 MB), copied in tile by tile |
| Time per character on the board | 84 µs | 30.2 ms |

Same neuron maths as every NetSilcon engine: int8 weights, int16 biases, 24-bit sums, ReLU, one rounded
shift per layer (shifts [10, 8, 8]). The quantization guarantees that no sum can leave 24 bits for any input.

## Results (`results/train_report.md`)

| Answer grader (blank context, answer must fit the question's topic) | LM-0 | LM-1 |
|---|---|---|
| seen wordings | 250 / 260 (96.2 %) | **260 / 260 (100 %)** |
| held-out wordings (never in training) | 138 / 260 (53.1 %) | 146 / 260 (56.2 %) |

- Test next-character accuracy: float 91.95 %, int8 91.49 % (the answers contain random numbers, so about 92 % is the ceiling).
- On the board, the 52 + 52 graded questions gave the same answers as Python: seen 52 / 52 correct, held-out 27 / 52.

**What this shows:** 58 times more parameters make the model perfect on wordings it has seen, but only a
little better on new wordings. The limit is the corpus (one device, a few hundred template wordings), not
the size of the network. Better generalisation needs more varied data, not just a bigger model.

## Training (`python/train_lm.py`, numpy, float32, CPU)

6 epochs (cosine learning rate), calibration grid for the int8 conversion, 2 epochs of quantization-aware
fine-tuning. The first run trained fully but ran out of memory in the final test evaluation; the int8 model
was then rebuilt exactly from the saved parameters (same random state, same calibration, validation
91.79 % both times) with `python train_lm.py --load --calib 0.999,0.9999,0.99 --qat-load`.
Logs: `results/logs/`. The corpus and grader are LM-0's (`../NetSilcon-LM-0/python/data`).

## Run it

```
cd ../NetSilcon-RV96/python
python rv96_host.py COM7 lm1 --vectors 52     # upload LM-1, demo + graded questions on the chip
```
The board needs the RV96 step-2 bitstream (weights from the SDRAM), see `../NetSilcon-RV96/README.md`.

## Limits

- One device's world (a pump), synthetic data, numbers in answers are not real sensor values.
- 30 ms per character: the SDRAM copy sets the speed (about 44 clocks per row of 96 weights).
- Upload takes 150 s over the 115200 baud serial link.
