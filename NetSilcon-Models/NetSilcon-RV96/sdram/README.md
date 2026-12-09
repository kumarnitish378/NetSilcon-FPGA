# NetSilcon-RV96 SDRAM step 1: the built-in 8 MB SDRAM, working

The Tang Nano 20K's FPGA (GW2AR-18) has a 64 Mbit SDRAM inside the same package: 8 MB,
32 bits wide, 4 banks x 2,048 rows x 256 columns. The RV96 array keeps its weights in block RAM
(512 rows per lane). Bigger models need this SDRAM. Step 1 is a controller of our own and a test
that fills all 8 MB and reads it back.

**Board result (10 Dec 2026): 0 wrong words over 5 full passes of all 8 MB (40 MB), 53.6 MB/s write,
57.2 MB/s read at 27 MHz.** `results/results_board.txt`, log `results/logs/20261210_005440_sdram_board.log`.

## Controller (`rtl/rv96_sdram.v`)

- Written for this project from the standard SDR SDRAM command set (no third-party code).
- CAS latency 2, burst length 8 (32 bytes), every access with auto-precharge, no open-row logic.
- Auto-refresh every 384 clocks (14.2 us; 2,048 rows must be refreshed within 32 ms).
- SDRAM clock = inverted 27 MHz clock. User side: `req`/`ack`, burst address `baddr[17:0]`,
  write data pulled word by word (`wtake`, `wword`), read data pushed (`rvalid`, `rdata`, `rcnt`).
- Address mapping (word address a[20:0]): column {a[9:5], a[2:0]}, bank a[4:3], row a[20:10].
  Sequential bursts rotate through the four banks.
- **Read capture delay** `rd_dly` (0..3): the real chip delivers read data one clock earlier
  than the simulation model. The board needs 0 (the default), the model needs 1.
  The `D` command changes it at run time; the host sweeps all four values.
- One burst takes about 16 clocks: 53.6 MB/s at 27 MHz. Used for weight streaming, that would be
  about 53 M int8 weights per second.

## Test top (`rtl/tangnano20k_sdram.v`), UART 115200

| Command | Reply |
|---|---|
| `Q` | `q` ready refreshes[4] chk |
| `D` d | `d` d chk (read capture delay) |
| `T` seed[4] n[3] | `T` errors first_addr expected got fill_clocks check_clocks refreshes chk |

Word at address a = `{a[10:0], a[20:0]} ^ seed`, so every word is different and an address
mix-up shows. LEDs: SDRAM ready, test running, error seen, heartbeat.

## Results

| | Result |
|---|---|
| Board, 5 seeds x 8 MB | 0 errors, 53.6 MB/s write, 57.2 MB/s read |
| Gowin | logic 989 (5 %), registers 832 (6 %), power estimate 133.6 mW |
| Simulation (Verilator) | 0 errors over 8 MB, 22,359 refreshes, 0 words lost, 0 timing violations |
| Mutation test | 8 / 10 caught; the 2 survivors still meet SDRAM timing at 27 MHz |

The first board build used the model's read timing and failed (word k returned word k+1).
That log is kept: `results/logs/20261210_004738_first_board_run_FAIL.log`.

## Run it

```
bash sdram/scripts/run_sdram_sim.sh          # simulation, about 8 s
python3 sdram/scripts/mutation_test.py       # 10 deliberate bugs
gw_sh sdram/scripts/gowin_sdram.tcl          # Gowin build -> impl/pnr/sdram.fs
python sdram/python/sdram_host.py COM7       # board test, logs to sdram/results/logs/
```

## Next

Step 2: the CPU loads model weights into the SDRAM, and the array streams them in tile by tile.
This lifts the 512-row limit. Larger models then become possible, at the cost of bandwidth.
