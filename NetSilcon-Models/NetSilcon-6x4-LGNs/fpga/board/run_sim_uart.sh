#!/usr/bin/env bash
# UART board top with all 4 circuits against the Python golden vectors (Icarus Verilog).
set -euo pipefail
cd "$(dirname "$0")"
iverilog -g2012 -o /tmp/lgn_uart.vvp tb_lgn_uart.v tangnano20k_lgn.v ns_uart.v ../exp01_w*/netsilcon_6x4_lgn_exp01_w*.v
vvp -n /tmp/lgn_uart.vvp | grep -E "UART top|RESULT|MISMATCH"
