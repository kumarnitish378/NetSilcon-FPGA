# NF4x4 network: wide32

Synthetic test network: 16 -> 32 -> 12 -> 4. Its second layer has 32 inputs (8 source groups). Random int8 weights.

- File: `wide32.json`. It holds the image (wiring + weights, hex), CRC-32 `5CCD0C1A`, the block placement, and golden vectors.
- Uses 12 of 16 neuron blocks and 3 wave(s).
- Golden vectors: 200. Made by `python/model/make_nets.py`.

- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
