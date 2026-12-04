#!/bin/bash
# Loadable engine over the UART in Icarus: uploads, runs, refusals (python/make_engine_tb.py).
set -e
cd "$(dirname "$0")/../.."
python3 python/make_engine_tb.py
cd fpga/engine
iverilog -g2012 -o /tmp/opengine.vvp opnet_engine.v ns_uart.v tangnano20k_opengine.v tb_opengine.v
vvp -n /tmp/opengine.vvp | grep -E "engine top|RESULT|byte"
