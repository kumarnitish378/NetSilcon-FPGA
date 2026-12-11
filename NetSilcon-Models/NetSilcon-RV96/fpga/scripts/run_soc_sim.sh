#!/bin/bash
# Full-system simulation (Verilator): firmware build -> command script -> simulate -> compare replies
# usage: run_soc_sim.sh [vectors per model] [full]   ("full": all five 64x6 models, 14 LM-0 questions)
set -e
cd "$(dirname "$0")/../.."
bash firmware/build.sh
python3 fpga/scripts/make_soc_tb.py "${1:-30}" ${2:-}
cd fpga/tb
verilator --binary --timing -j 2 -Wno-fatal -Wno-lint -Wno-style --top-module tb_soc -o vsoc \
    ../third_party/picorv32/picorv32.v ../rtl/rv96_npu.v ../rtl/rv96_soc.v ../rtl/rv96_sdport.v \
    ../../sdram/rtl/rv96_sdram.v ../../sdram/tb/sdram_model.v ../board/ns_uart.v tb_soc.v \
    -Mdir obj > /dev/null
obj/vsoc | grep -v "^command .* done"
python3 ../scripts/check_soc.py
