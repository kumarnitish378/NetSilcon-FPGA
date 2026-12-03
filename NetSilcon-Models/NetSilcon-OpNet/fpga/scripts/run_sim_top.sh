#!/bin/bash
# Board top in Icarus: info, 300 frames per equation, a bad-checksum frame.
# The board build holds the drive equation only: both equations together need 36,100 logic cells
# (174 % of the GW2AR-18). To simulate both: add models/rover/rover_opnet.json and gen/rover_opnet.v.
set -e
cd "$(dirname "$0")/../.."
python3 python/make_board.py models/drive/drive_opnet.json
cd fpga/tb
iverilog -g2012 -o /tmp/opnet_top.vvp ../gen/drive_opnet.v ../board/ns_uart.v ../board/tangnano20k_opnet.v tb_opnet_top.v
vvp -n /tmp/opnet_top.vvp | grep -E "top:|RESULT|got"
