#!/bin/bash
# Mutation test for the loadable engine: each mutant is one deliberate bug; the UART testbench must fail.
cd "$(dirname "$0")/../engine"
caught=0; total=0
mut() {  # desc, file, sed expression
  total=$((total+1)); d=/tmp/engmut_$total; rm -rf $d; mkdir -p $d; cp *.v $d/
  sed -i "$3" $d/$2
  if cmp -s $d/$2 $2; then echo "NOT APPLIED: $1"; return; fi
  out=$(cd $d && iverilog -g2012 -o sim opnet_engine.v ns_uart.v tangnano20k_opengine.v tb_opengine.v 2>&1 && timeout 60 vvp -n sim | grep -E "RESULT|TIMEOUT")
  if echo "$out" | grep -q PASS; then echo "NOT caught: $1"; else caught=$((caught+1)); echo "caught:     $1"; fi
}
mut "mul without rounding"            opnet_engine.v 's/(prod + 48.sd512)/(prod)/'
mut "min and max swapped"             opnet_engine.v 's/((u < v) ? u48 : v48)/((u > v) ? u48 : v48)/'
mut "negative shift term added"       opnet_engine.v "0,/(o\[31:30\] == 2'b11) ? -(x <<< o\[29:25\])/s//(o[31:30] == 2'b11) ? (x <<< o[29:25])/"
mut "node clamp removed"              opnet_engine.v 's/(r_raw > LIM) ? LIM : (r_raw < -LIM) ? -LIM : r_raw/r_raw/'
mut "output rounding removed"         opnet_engine.v 's/- acc48 + 48.sd512)/- acc48)/'
mut "accumulator not cleared"         opnet_engine.v "s/3'd4: acc <= {{16{u\[23\]}}, u};/3'd4: acc <= acc + {{16{u[23]}}, u};/"
mut "operand offset ignored"          opnet_engine.v 's/((s >>> G) + c)/(s >>> G)/'
mut "CRC polynomial wrong"            tangnano20k_opengine.v 's/32.hEDB88320/32'"'"'hEDB88321/'
mut "second program slot not used"    opnet_engine.v 's/prog_ra <= {cur, pc}/prog_ra <= {2'"'"'d0, pc}/'
echo "mutants caught: $caught / $total"
