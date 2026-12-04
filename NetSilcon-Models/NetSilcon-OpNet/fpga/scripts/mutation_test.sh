#!/bin/bash
# Mutation test: put a deliberate bug in the generated Verilog; the golden-vector test must fail.
#   bash fpga/scripts/mutation_test.sh models/drive/drive_opnet.json
cd "$(dirname "$0")/../.."
MODEL=$1; caught=0; total=0
for m in 1 2 3 4 5 6; do
  desc=$(python3 -c "import sys;sys.path.insert(0,'python');import gen_verilog as g;print(g.MUTANTS[$m])")
  if ! python3 -c "import sys,json;sys.path.insert(0,'python');import gen_verilog as g;sys.exit(0 if g.applicable(json.load(open('$MODEL')),$m) else 1)"; then
    echo "n/a:        $desc (does not apply to this equation)"; continue; fi
  out=$(bash fpga/scripts/run_sim.sh "$MODEL" $m 2>&1 | tail -1)
  total=$((total+1))
  if echo "$out" | grep -q FAIL; then caught=$((caught+1)); echo "caught:     $desc";
  else echo "NOT caught: $desc ($out)"; fi
done
echo "mutants caught: $caught / $total"
