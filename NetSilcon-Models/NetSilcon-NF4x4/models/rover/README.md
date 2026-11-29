# NF4x4 network: rover

The trained NetSilcon-6x4 rover v2 model, mapped onto the fabric.

- File: `rover.json`. It holds the image (wiring + weights, hex), CRC-32 `68C06D64`, the block placement, and golden vectors.
- Uses 9 of 16 neuron blocks and 5 wave(s).
- Golden vectors: 576. Made by `python/model/make_nets.py`.
- Also equal to its own NetSilcon-6x4 golden vectors: NetSilcon-6x4/models/rover/rover.json (crc16 295B)
- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
