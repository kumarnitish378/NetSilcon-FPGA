#!/bin/bash
# Generate the Verilog for a trained equation and check it against its golden vectors in Icarus.
#   bash fpga/scripts/run_sim.sh models/drive/drive_opnet.json [mutant]
set -e
cd "$(dirname "$0")/../.."
MODEL=$1; MUT=${2:-0}
NAME=$(python3 -c "import json,sys;print(json.load(open('$MODEL'))['name'])")
OUT=fpga; [ "$MUT" != 0 ] && OUT=/tmp/opnet_mut_$NAME_$MUT
python3 python/gen_verilog.py "$MODEL" --mutate "$MUT" --out "$OUT" > /tmp/gen_${NAME}_$MUT.txt
[ "$MUT" = 0 ] && head -1 /tmp/gen_${NAME}_$MUT.txt
cd "$OUT/tb"
iverilog -g2012 -o /tmp/sim_${NAME}_$MUT ../gen/$NAME.v tb_$NAME.v
vvp -n /tmp/sim_${NAME}_$MUT | grep -E "mismatches|RESULT"
