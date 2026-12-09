#!/bin/bash
# SDRAM step 1 simulation (Verilator): board top + SDRAM model, full 8 MB fill and check
set -e
cd "$(dirname "$0")/../tb"
verilator --binary --timing -j 2 -Wno-fatal -Wno-lint -Wno-style --top-module tb_sdram -o vsd \
    ../rtl/rv96_sdram.v ../rtl/tangnano20k_sdram.v ../../fpga/board/ns_uart.v sdram_model.v tb_sdram.v \
    -Mdir obj > /dev/null
time obj/vsd | grep -v "^- "
