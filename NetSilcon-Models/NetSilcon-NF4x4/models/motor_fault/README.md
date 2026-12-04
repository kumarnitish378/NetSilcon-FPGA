# NF4x4 network: motor_fault

The trained NetSilcon-6x4 motor fault model (4 -> 6 -> 6 -> 6 -> 6 -> 2), mapped onto the fabric. Built into the bitstream.

- File: `motor_fault.json`. It holds the image (wiring + weights, hex), CRC-32 `C4F2D5C7`, the block placement, and golden vectors.
- Uses 9 of 16 neuron blocks and 5 wave(s).
- Golden vectors: 576. Made by `python/model/make_nets.py`.
- Also equal to its own NetSilcon-6x4 golden vectors: NetSilcon-6x4/models/motor_fault/motor_fault.json (crc16 5496)
- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
