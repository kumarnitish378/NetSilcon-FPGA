#!/bin/bash
# Open-source build for the Tang Nano 20K: Yosys -> nextpnr-himbaechel -> gowin_pack (Apicula)
#   pip install yowasp-yosys yowasp-nextpnr-himbaechel-gowin apycula
# Gives a resource and timing ESTIMATE; the Gowin EDA build is the reference.
set -e
cd "$(dirname "$0")/.."
mkdir -p build && cp fw/fw_b*.mem build/ && cd build
SRC="../third_party/picorv32/picorv32.v ../rtl/rv96_npu.v ../rtl/rv96_soc.v ../board/ns_uart.v ../board/tangnano20k_rv96.v"
yowasp-yosys -q -l synth.log -p "read_verilog $SRC; synth_gowin -family gw2a -top tangnano20k_rv96 -json rv96.json"
yowasp-nextpnr-himbaechel-gowin --json rv96.json --write rv96_pnr.json \
  --device GW2AR-LV18QN88C8/I7 --vopt family=GW2A-18C --vopt cst=../board/tangnano20k_rv96.cst --freq 27 > pnr.log 2>&1
{ grep -A30 "Device utilisation" pnr.log | grep -E "LUT4|ALU|DFF|BSRAM|MULT|IOB|RAM16" | grep -vE ": +0/"; grep "Max frequency" pnr.log | tail -1; } | tee resources_opensource.txt
if command -v gowin_pack >/dev/null; then gowin_pack -d GW2A-18C -o rv96.fs rv96_pnr.json && echo "Bitstream: fpga/build/rv96.fs"; fi
