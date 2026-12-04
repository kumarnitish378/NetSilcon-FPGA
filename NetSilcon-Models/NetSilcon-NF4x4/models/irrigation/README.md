# NF4x4 network: irrigation

The trained NetSilcon-6x4 irrigation model, mapped onto the fabric.

- File: `irrigation.json`. It holds the image (wiring + weights, hex), CRC-32 `2804EF04`, the block placement, and golden vectors.
- Uses 9 of 16 neuron blocks and 5 wave(s).
- Golden vectors: 576. Made by `python/model/make_nets.py`.
- Also equal to its own NetSilcon-6x4 golden vectors: NetSilcon-6x4/models/irrigation/irrigation.json (crc16 8F33)
- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
