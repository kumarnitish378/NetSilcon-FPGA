#!/bin/bash
# Board top in Icarus: both short-constant (k2) equations behind the UART: info, 300 frames per
# equation, a bad-checksum frame. (With full 14-bit constants both together needed 174 % of the logic.)
set -e
cd "$(dirname "$0")/../.."
python3 python/make_board.py models/drive/drive_opnet_k2.json models/rover/rover_opnet_k2.json
cd fpga/tb
iverilog -g2012 -o /tmp/opnet_top.vvp ../gen/drive_opnet.v ../gen/rover_opnet.v ../board/ns_uart.v ../board/tangnano20k_opnet.v tb_opnet_top.v
vvp -n /tmp/opnet_top.vvp | grep -E "top:|RESULT|got"
