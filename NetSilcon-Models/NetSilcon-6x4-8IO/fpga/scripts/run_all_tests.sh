#!/bin/bash
# Every simulation test in one go (needs Icarus Verilog + Python 3 with numpy).
# Full output of each step goes to results/logs/sim_*.log
set -e
cd "$(dirname "$0")"
LOG=../../results/logs; mkdir -p $LOG
echo "######## 0. Python model self-check";                                    python3 ../../python/model/nn8.py | tee $LOG/sim_0_python.log
echo "######## 1. Network vs Python (3 phase modes) + board self-test";        bash run_sim.sh      > $LOG/sim_1_network.log 2>&1; grep -E "=====|Mismatches|Class err|Latency|Tie|RESULT|8IO:" $LOG/sim_1_network.log
echo "######## 2. Live UART inference";                                       bash run_sim_uart.sh > $LOG/sim_2_uart.log 2>&1;    grep -E "Frames|mismatches|errors|Latency|Resync|RESULT" $LOG/sim_2_uart.log
echo "######## 3. Model upload over UART (CRC, timeout, 2 models)";           bash run_sim_load.sh > $LOG/sim_3_load.log 2>&1;    grep -E "^[0-9]|load reply|vectors|RESULT" $LOG/sim_3_load.log
echo "######## 4. Mutation test";                                             bash mutation_test.sh > $LOG/sim_4_mutation.log 2>&1; tail -2 $LOG/sim_4_mutation.log
