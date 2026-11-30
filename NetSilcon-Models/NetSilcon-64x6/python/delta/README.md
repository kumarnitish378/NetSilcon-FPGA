# Change-driven (delta) inference: study on NetSilcon-64x6

**Status: simulation only** (Python, bit-exact int8 maths of the engine). No RTL yet.

## Idea
A network that runs next to a sensor sees almost the same input at every step. Instead of
recomputing every layer, keep each layer's accumulators from the previous step and add
`W[:, j] * (new_j - old_j)` only for the inputs `j` that changed. The accumulator is a sum of
integers, so this gives **exactly** the same result as recomputing. A layer whose inputs did
not change is skipped, together with every layer after it.

This fits the NetSilcon-64x6 engine directly: it already streams **one input per clock** into
64 MAC lanes, reading weight column `j` for input `j`. A delta engine streams only the changed
inputs. Cost model: a full layer is `N_in + 4` clocks (448 per inference); a delta layer is
`changed + 4`, plus 2 clocks to find the changes.

## Result (`delta_study.py`, log `results/logs/20261130_092322_delta.log`)
Maze model driving 20 unseen test mazes (4x4 and 6x6 cells), 42,009 decisions at 20 Hz:

| | Value |
|---|---|
| Steps where at least one input changed | 97.2 % (the rover is always moving) |
| Inputs changed per step | 6.2 of 16 |
| Changed inputs per layer | L1 6.2/16, L2 16.0/64, L3 8.8/64, L4 7.9/64, L5 5.3/64, L6 5.0/64, L7 6.5/64 |
| Exact delta vs full recomputation | **0 different answers** in 42,009 |
| Clocks per decision (exact) | **95.8 vs 448 (21.4 %), 4.7x fewer** |
| Multiply-adds (exact) | 14.5 % of full |

The saving does not come from idle frames (the input changes at 97 % of steps) but from
sparse change inside the network: after ReLU and requantization most hidden activations keep
their value from one step to the next.

Thresholded delta (approximate, as in the delta-network literature): ignore input changes of
at most `T` steps of 127 (`T` = 1 is about 3 cm of LiDAR distance). Closed loop, same 20 mazes:

| T | Clocks / decision | vs full | Solved | Crashes | Avg time |
|---|---|---|---|---|---|
| 0 (exact) | 95.8 | 21.4 % | 19/20 | 0 | 78.9 s |
| 1 | 91.1 | 20.3 % | 20/20 | 0 | 83.4 s |
| 2 | 87.2 | 19.5 % | 20/20 | 0 | 83.6 s |
| 4 | 76.8 | 17.1 % | 20/20 | 0 | 87.4 s |
| 8 | 61.3 | 13.7 % | 20/20 | 0 | 91.9 s |

(T = 0 in Part B is the exact delta engine driving the rover, so it behaves exactly like the
normal model: 19/20. With a threshold the drive changes slightly; here it still solved all 20.)

## What a hardware version would need
- Previous activations per layer: 16 + 6 x 64 bytes (about 3.2 kbit) and a change list.
- Previous accumulators: 6 x 64 + 16 sums of 24 bits (about 9.6 kbit). In registers this is
  too much next to the current design on the GW2AR-18; it needs distributed RAM or a narrower
  stored value. This is the open engineering question.
- Clock gating or simply fewer clocks: fewer clocks means the engine idles longer between
  sensor frames, which is where the energy saving would come from (not measured).

Run: `python delta_study.py` (about 2 minutes).
