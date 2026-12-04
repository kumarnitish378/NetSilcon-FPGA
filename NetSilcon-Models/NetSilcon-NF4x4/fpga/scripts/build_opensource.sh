#!/bin/bash
# Open-source build for the Tang Nano 20K: Yosys -> nextpnr-himbaechel -> gowin_pack (Apicula)
#   pip install yowasp-yosys yowasp-nextpnr-himbaechel-gowin apycula
#   bash fpga/scripts/build_opensource.sh      -> build/nf44.fs + resource/timing summary
set -e
cd "$(dirname "$0")/.."
mkdir -p build ../results/logs && cp gen/*.mem gen/*.vh build/ && cd build
YOSYS=$(command -v yosys || command -v yowasp-yosys)
PNR=$(command -v nextpnr-himbaechel || command -v yowasp-nextpnr-himbaechel-gowin)
SRC="../rtl/nf_requant.v ../rtl/nf_block.v ../rtl/nf_fabric.v ../board/nf_loader.v ../board/ns_uart.v ../board/tangnano20k_nf.v"
"$YOSYS" -q -l synth.log -p "read_verilog -I../gen $SRC; synth_gowin -family gw2a -top tangnano20k_nf -json nf.json"
"$PNR" --json nf.json --write nf_pnr.json \
  --device GW2AR-LV18QN88C8/I7 --vopt family=GW2A-18C --vopt cst=../board/tangnano20k_nf.cst --freq 27 > pnr.log 2>&1
{ grep -A26 "Device utilisation" pnr.log | grep -E "LUT4|ALU|DFF|BSRAM|RAM16|MULT|IOB" | grep -vE ": +0/"; grep "Max frequency" pnr.log | tail -1; } | tee resources_opensource.txt
cp resources_opensource.txt ../../results/logs/resources_opensource_$(date +%Y%m%d_%H%M%S).txt
if command -v gowin_pack >/dev/null; then gowin_pack -d GW2A-18C -o nf44.fs nf_pnr.json && echo "Bitstream: fpga/build/nf44.fs"; fi
