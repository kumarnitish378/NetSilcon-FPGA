# NF4x4 network: rnn

Synthetic recurrent network: H(8) from [inputs, previous H], O(4) from H. State is kept between inferences. Random int8 weights.

- File: `rnn.json`. It holds the image (wiring + weights, hex), CRC-32 `C511D52F`, the block placement, and golden vectors.
- Uses 3 of 16 neuron blocks and 2 wave(s).
- Golden vectors: 200 (one sequence, state carried from vector to vector). Made by `python/model/make_nets.py`.

- Simulation: bit-exact in `tb_fabric` (see `../../results/logs/sim_*.log`). Not run on the board yet.
