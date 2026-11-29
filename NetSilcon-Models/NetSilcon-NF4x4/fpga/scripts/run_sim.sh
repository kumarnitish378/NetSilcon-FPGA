#!/bin/bash
# Icarus Verilog: one fabric build runs all test networks (tb_fabric), then the UART top (tb_top).
# Run from anywhere (WSL Ubuntu):  bash fpga/scripts/run_sim.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p sim ../results/logs
cp gen/*.mem gen/*.vh sim/
cd sim
LOG=../../results/logs/sim_$(date +%Y%m%d_%H%M%S).log
RTL="../rtl/nf_requant.v ../rtl/nf_block.v ../rtl/nf_fabric.v ../board/nf_loader.v"
{
iverilog -g2012 -I../gen -o fabric.vvp $RTL ../tb/tb_fabric.v
vvp -n fabric.vvp $@ | grep -E "step|RESULT|MISMATCH|FAIL|REFUSED"
if [ -f ../tb/tb_top.v ]; then
iverilog -g2012 -I../gen -o top.vvp $RTL ../board/ns_uart.v ../board/tangnano20k_nf.v ../tb/tb_top.v
vvp -n top.vvp | grep -E "RESULT|MISMATCH|>>"
fi
} 2>&1 | tee "$LOG"
echo "log: $LOG"
