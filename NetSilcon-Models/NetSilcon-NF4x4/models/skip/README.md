# NF4x4 network: skip

Synthetic test network with skip connections and two output heads: A from inputs, B from A, C from [inputs, B], D from [A, B]. Random int8 weights.

- File: `skip.json`. It holds the image (wiring + weights, hex), CRC-32 `CF6334DD`, the block placement, and golden vectors.
- Uses 7 of 16 neuron blocks and 3 wave(s).
- Golden vectors: 200. Made by `python/model/make_nets.py`.

- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
