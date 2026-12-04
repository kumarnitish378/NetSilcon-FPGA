# NetSilcon-6x4-8IO architecture

Same building blocks as NetSilcon-6x4 (see `../../NetSilcon-6x4/docs/architecture.md`); this page
lists only what is different.

## Network block (`fpga/rtl/netsilcon_top.v`)

```
param port (we, addr 8 bit, data 16 bit)
   -> decoder: addr < 204 weight | < 236 bias | 236..240 shift
   -> w_mem 204 x 8 bit, b_mem 32 x 16 bit, sh1..sh5 4 bit   (registers, initialised from fpga/gen)

x_in 64 bit -> L1 (8->6, PHASES 4) -> L2 (6->6, 3) -> L3 (6->6, 3) -> L4 (6->6, 3) -> L5 (6->8, 3) -> y_out 64 bit
                weights 0..47        48..83           84..119          120..155         156..203
                biases  0..5         6..11            12..17           18..23           24..31
y_out -> argmax (first largest wins) -> cls 3 bit
```

## One layer with P phases (`fpga/rtl/nn_layer.v`)

Each neuron has `N_IN / P` multipliers. A small phase counter `ph` (0..P-1) selects which
slice of the inputs and weights reaches them:

| Clock | Selected into `xs_r`/`ws_r` | Multiply-add (from the registers) |
|---|---|---|
| 1 | slice 0 of the **live** input `x` (also copied into latch `xr`) | - |
| 2..P | slice k of the **latched** input `xr` | slice k-1: `acc_r = (bias or acc_r) + products` |
| P+1 | - | last slice: `acc_f = acc_r + products` |
| P+2 | - | ReLU (sign bit), + 2^(s-1), >>> s, clamp -> `y` |

The operand registers keep the selector out of the multiply-add path (Gowin Fmax 27.2 -> 32.3 MHz).

The input only has to be valid in the `in_valid` clock (the testbench scrambles it afterwards, and
the mutation test proves the latch is needed). A new input may arrive every P clocks. The control
flip-flops `ph`, `sv` (sum valid) and `out_valid` travel with the data.

| Mode | Multipliers | Latency | New input every |
|---|---|---|---|
| L1 P=4, L2..L5 P=3 (board) | 64 | 6 + 4·5 = 26 clocks | 4 clocks |
| all P=2 | 102 | 20 clocks | 2 clocks |
| all P=1 (`FAST = 1`) | 204 | 15 clocks | 1 clock |

## Loader (`fpga/board/ns_loader.v`)

Unchanged method: bytes go to a staging RAM while a CRC-16 unit runs over them; image followed by its
own CRC leaves remainder 0, so one comparator decides. The counters are 9 bit now (275 bytes). Copy:
273 + 1 clocks = 10.1 µs at 27 MHz. Bias bytes 204..267 are joined low byte first; shift bytes
268..272 go to addresses 236..240.
