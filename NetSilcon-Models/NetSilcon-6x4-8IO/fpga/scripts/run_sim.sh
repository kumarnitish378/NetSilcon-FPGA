#!/bin/bash
# Simulate NetSilcon-6x4-8IO against the Python golden vectors in three modes, plus the board self-test.
set -e
cd "$(dirname "$0")/.."
mkdir -p sim && cp gen/*.mem sim/ && cd sim
for M in "4 3" "2 2" "1 1"; do
  set -- $M
  echo "===== L1 PHASES=$1, L2..L5 PHASES=$2"
  iverilog -g2005 -I ../gen -P tb_netsilcon.P1=$1 -P tb_netsilcon.P=$2 -o n$1$2.vvp ../tb/tb_netsilcon.v ../rtl/netsilcon_top.v ../rtl/nn_layer.v
  vvp -n n$1$2.vvp | grep -v finish
done
if [ -f ../tb/tb_board.v ]; then
  echo "===== Board self-test (Tang Nano 20K top)"
  iverilog -g2005 -I ../gen -o board.vvp ../tb/tb_board.v ../board/tangnano20k_selftest.v ../rtl/netsilcon_top.v ../rtl/nn_layer.v
  vvp -n board.vvp | grep -v finish
fi
