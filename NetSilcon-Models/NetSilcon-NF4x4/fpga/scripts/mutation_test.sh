#!/bin/bash
# Mutation test: break the RTL on purpose in small ways; tb_fabric MUST fail.
# Run from anywhere (WSL Ubuntu):  bash fpga/scripts/mutation_test.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p sim/mut ../results/logs
cp gen/*.mem gen/*.vh sim/mut/
cd sim/mut
LOG=../../../results/logs/mutation_$(date +%Y%m%d_%H%M%S).log
caught=0; total=0
run() {   # $1 = name, $2 = file (rtl/ or board/), $3 = sed expression
    cp ../../rtl/*.v ../../board/nf_loader.v .
    f=$(basename "$2"); sed -i "$3" "$f"
    if cmp -s "$f" "../../$2"; then echo "  [$1] sed did not change $f (mutation not applied)"; return; fi
    total=$((total+1))
    R=$( (iverilog -g2012 -I. -o m.vvp nf_requant.v nf_block.v nf_fabric.v nf_loader.v ../../tb/tb_fabric.v 2>&1 && vvp -n m.vvp +n=40) | grep RESULT || echo "RESULT compile/run error")
    if echo "$R" | grep -q PASS; then echo "  [$1] NOT caught: $R"; else caught=$((caught+1)); echo "  [$1] caught: $R"; fi
}
{
run "rounding constant removed"      rtl/nf_requant.v 's/(25.sd1 <<< (s - 5.d1))/25'"'"'sd0/'
run "ReLU flag ignored"              rtl/nf_fabric.v  's/.relu(b_relu\[nxt\])/.relu(1'"'"'b0)/'
run "wave select ignored"            rtl/nf_fabric.v  's/assign in_wave\[k\] = c\[0\] \&\& (c\[3:1\] == w);/assign in_wave[k] = c[0];/'
run "source group index wrong"       rtl/nf_block.v   's/src\[wi\[4:2\]\*5 +: 5\]/src[wi[3:1]*5 +: 5]/'
run "input lanes reversed"           rtl/nf_block.v   's/grp\[lane_d\*8 +: 8\]/grp[(2'"'"'d3 - lane_d)*8 +: 8]/'
run "bias high byte dropped"         rtl/nf_block.v   's/K_HI:    p\[j\*16 +: 16\] <= {rdata\[j\*8 +: 8\], 8.h00};/K_HI:    p[j*16 +: 16] <= 16'"'"'d0;/'
run "output groups swapped"          rtl/nf_fabric.v  's/sel_out(g\[9:5\]), sel_out(g\[4:0\])/sel_out(g[4:0]), sel_out(g[9:5])/'
run "commit outputs of every block"  rtl/nf_fabric.v  's/pend <= in_wave; ql/pend <= 16'"'"'hFFFF; ql/'
run "CRC check disabled"             board/nf_loader.v 's/if (rx_crc == ~crc) begin/if (1) begin/'
run "loader writes the active bank"  rtl/nf_fabric.v  's/if (cfg_we)  cfg\[{~bank, cfg_k}\] <= cfg_d;/if (cfg_we)  cfg[{bank, cfg_k}] <= cfg_d;/'
echo "MUTATION: $caught / $total mutants caught"
} 2>&1 | tee "$LOG"
