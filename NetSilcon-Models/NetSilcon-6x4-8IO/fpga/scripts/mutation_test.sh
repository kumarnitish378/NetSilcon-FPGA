#!/bin/bash
# Mutation test: break the design on purpose, one bug at a time. Every mutant must make a test FAIL.
# Network mutants run tb_netsilcon (board mode: L1 PHASES=4, L2..L5 PHASES=3); loader mutants run tb_load.
set -e
cd "$(dirname "$0")/.."
mkdir -p sim/mut && cp gen/*.mem sim/mut/ && cd sim/mut
python3 ../../scripts/make_tb_load.py > /dev/null
M=(
 "rtl/nn_layer.v|(d_first ? bias : acc_r) + psum|bias + psum|partial sum forgotten between phases"
 "rtl/nn_layer.v|(ph == 0) ? x : xr|x|later slices read the live input, not the latched one"
 "rtl/nn_layer.v|(RELU \&\& acc_f\[19\])|(1'b0)|ReLU removed"
 "rtl/nn_layer.v|(act + \$signed(halfu))|(act)|rounding removed"
 "rtl/nn_layer.v|if (sv) y|if (out_valid) y|output register captures one clock late"
 "rtl/nn_layer.v|always @(posedge clk) xs_r <= src|always @* xs_r = src|operand register removed (timing stage skipped)"
 "rtl/netsilcon_top.v|W\[156\*8 +: 48\*8\]|W[155*8 +: 48*8]|output-layer weight slice off by one"
 "rtl/netsilcon_top.v|> best)|>= best)|argmax tie goes to the last output"
 "rtl/netsilcon_top.v|8'd240: sh5|8'd241: sh5|output shift address wrong"
 "board/ns_loader.v|if (crc == 16'h0000)|if (1'b1)|CRC check skipped"
 "board/ns_loader.v|param_data <= {rd, lo}|param_data <= {lo, rd}|bias bytes swapped"
)
caught=0; i=0
for m in "${M[@]}"; do
  IFS='|' read -r f a b what <<< "$m"; i=$((i+1))
  rm -rf src && mkdir -p src/rtl src/board src/tb && cp ../../rtl/*.v src/rtl/ && cp ../../board/*.v src/board/ && cp ../../tb/* src/tb/
  python3 - "$f" "$a" "$b" <<'PY'
import sys, re
f, a, b = sys.argv[1:]
a = a.replace("\\", ""); s = open("src/" + f).read()
assert a in s, "pattern not found: " + a
open("src/" + f, "w").write(s.replace(a, b))
PY
  if [[ $f == board/* ]]; then
    iverilog -g2005 -I ../../gen -I src/tb -o m.vvp src/tb/tb_load.v src/board/tangnano20k_uart.v src/board/ns_uart.v src/board/ns_loader.v src/rtl/netsilcon_top.v src/rtl/nn_layer.v
  else
    iverilog -g2005 -I ../../gen -o m.vvp src/tb/tb_netsilcon.v src/rtl/netsilcon_top.v src/rtl/nn_layer.v
  fi
  if vvp -n m.vvp | grep -q "RESULT: PASS"; then echo "  $i. NOT caught : $what"; else echo "  $i. caught     : $what"; caught=$((caught+1)); fi
done
echo "Mutants caught: $caught / ${#M[@]}"
[ $caught -eq ${#M[@]} ] && echo "RESULT: PASS - every mutant was caught" || echo "RESULT: FAIL"
