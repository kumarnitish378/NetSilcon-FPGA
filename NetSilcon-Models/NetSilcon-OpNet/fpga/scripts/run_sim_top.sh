#!/bin/bash
# Board top (both equations behind the UART) in Icarus: info, 600 frames, a bad-checksum frame.
set -e
cd "$(dirname "$0")/../.."
python3 python/make_board.py models/drive/drive_opnet.json models/rover/rover_opnet.json
cd fpga/tb
iverilog -g2012 -o /tmp/opnet_top.vvp ../gen/drive_opnet.v ../gen/rover_opnet.v ../board/ns_uart.v ../board/tangnano20k_opnet.v tb_opnet_top.v
vvp -n /tmp/opnet_top.vvp | grep -E "top:|RESULT|got"
