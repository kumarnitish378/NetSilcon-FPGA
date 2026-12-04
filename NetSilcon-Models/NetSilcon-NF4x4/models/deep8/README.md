# NF4x4 network: deep8

Synthetic test network: 4 -> 4 x 7 -> 4, 8 layers, uses all 8 waves. Random int8 weights.

- File: `deep8.json`. It holds the image (wiring + weights, hex), CRC-32 `8D402311`, the block placement, and golden vectors.
- Uses 8 of 16 neuron blocks and 8 wave(s).
- Golden vectors: 200. Made by `python/model/make_nets.py`.

- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
