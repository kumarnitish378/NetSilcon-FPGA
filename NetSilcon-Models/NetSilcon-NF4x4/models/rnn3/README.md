# NF4x4 network: rnn3

Synthetic network with feedback from the output layer: A from inputs, B from [A, previous C], C from B. Random int8 weights.

- File: `rnn3.json`. It holds the image (wiring + weights, hex), CRC-32 `05CE862D`, the block placement, and golden vectors.
- Uses 4 of 16 neuron blocks and 3 wave(s).
- Golden vectors: 200 (one sequence, state carried from vector to vector). Made by `python/model/make_nets.py`.

- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
