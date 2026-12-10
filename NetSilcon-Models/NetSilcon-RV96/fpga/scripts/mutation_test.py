"""Mutation test: put one deliberate bug at a time into the hardware or firmware and check that
the tests notice (the NPU random-tile test and the full-system test). A test suite that passes
with a bug inside would not prove much.  usage: python3 fpga/scripts/mutation_test.py"""
import os, shutil, subprocess, sys
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))

MUTANTS = [
    ("weight read as unsigned", "fpga/rtl/rv96_npu.v",
     "p_v[j*16 +: 16] <= x * $signed(wq[j*8 +: 8]);", "p_v[j*16 +: 16] <= x * $signed({1'b0, wq[j*8 +: 8]});"),
    ("bias high byte not * 256", "fpga/rtl/rv96_npu.v",
     "{wq[j*8 +: 8], 8'h00};", "{{8{wq[j*8+7]}}, wq[j*8 +: 8]};"),
    ("last weight skipped", "fpga/rtl/rv96_npu.v",
     "(t < r_ni + 10'd2) ? K_W", "(t < r_ni + 10'd1) ? K_W"),
    ("input address off by one", "fpga/rtl/rv96_npu.v",
     "r_xa + {1'b0, t} - 11'd2", "r_xa + {1'b0, t} - 11'd1"),
    ("output address off by one", "fpga/rtl/rv96_npu.v",
     "r_ya + {4'd0, oc} - 11'd3", "r_ya + {4'd0, oc} - 11'd2"),
    ("no rounding", "fpga/rtl/rv96_npu.v",
     "(s == 5'd0) ? 25'sd0 : (25'sd1 <<< (s - 5'd1))", "25'sd0"),
    ("ReLU ignored", "fpga/rtl/rv96_npu.v",
     "(relu && acc_in[23]) ? 25'sd0", "1'b0 ? 25'sd0"),
    ("clamp at 126", "fpga/rtl/rv96_npu.v",
     "if (r_d) y <= (v > 25'sd127) ? 8'd127 : v[7:0];", "if (r_d) y <= (v > 25'sd126) ? 8'd126 : v[7:0];"),
    ("argmax: last one wins ties", "fpga/rtl/rv96_npu.v",
     "$signed(yq) > $signed(amax_val)", "$signed(yq) >= $signed(amax_val)"),
    ("weight bank decoded from wrong bits", "fpga/rtl/rv96_soc.v",
     "dma_bank : mem_addr[15:11])", "dma_bank : mem_addr[14:10])"),
    ("receive FIFO only 4 bytes", "fpga/rtl/rv96_soc.v",
     "wire       f_push = rx_v && f_n != 7'd64;", "wire       f_push = rx_v && f_n != 7'd4;"),
    ("firmware: CRC not checked", "firmware/main.c",
     "if (got != crc) { load_reply(1); return; }", "if (0) { load_reply(1); return; }"),
    ("firmware: tiles 95 lanes apart", "firmware/main.c",
     "base += ni[l] + 2; lane0 += LANES; rem -= n;", "base += ni[l] + 2; lane0 += LANES - 1; rem -= n;"),
    ("firmware: LM window slides 1 byte short", "firmware/main.c",
     "    } else xs += emb;", "    } else xs += emb - 1;"),
    # step 2: weights streamed from the SDRAM
    ("keep ignored: sums cleared every tile", "fpga/rtl/rv96_npu.v",
     "wire            clr   = run && t == 10'd0 && !r_kp;", "wire            clr   = run && t == 10'd0;"),
    ("no_drain ignored", "fpga/rtl/rv96_npu.v",
     "if (r_nd) busy <= 1'b0; else drain <= 1'b1;", "drain <= 1'b1;"),
    ("copy engine: words of a burst one bank off", "fpga/rtl/rv96_sdport.v",
     "w_bank <= {d_part, rcnt} ;", "w_bank <= {d_part, rcnt + 3'd1} ;"),
    ("copy engine: rows two apart", "fpga/rtl/rv96_sdport.v",
     "d_row <= d_row + 9'd1;", "d_row <= d_row + 9'd2;"),
    ("firmware: every chunk reads the first inputs", "firmware/main.c",
     "NPU_XA = src + done;", "NPU_XA = src;"),
    ("firmware: 2 bursts per weight row", "firmware/main.c",
     "burst += rows; burst += rows; burst += rows;", "burst += rows; burst += rows;"),
    ("firmware: SDRAM upload burst address not advanced", "firmware/main.c",
     "SD_WR = burst++;", "SD_WR = burst;"),
]


def run(cmd, cwd):
    r = subprocess.run(cmd, cwd=cwd, shell=True, capture_output=True, text=True, timeout=1800)
    return r.stdout + r.stderr


def main():
    caught = 0
    first = int(sys.argv[1]) if len(sys.argv) > 1 else 0      # resume: skip the first N mutants
    for name, path, old, new in MUTANTS[first:]:
        work = "/tmp/rv96_mut"
        shutil.rmtree(work, ignore_errors=True)
        shutil.copytree(ROOT, work, ignore=shutil.ignore_patterns("results", "docs", "build", "*.elf", "obj"))
        # the model sources live in the sibling folders
        os.symlink(os.path.join(ROOT, "..", "NetSilcon-64x6"), "/tmp/NetSilcon-64x6") if not os.path.exists("/tmp/NetSilcon-64x6") else None
        os.symlink(os.path.join(ROOT, "..", "NetSilcon-LM-0"), "/tmp/NetSilcon-LM-0") if not os.path.exists("/tmp/NetSilcon-LM-0") else None
        f = os.path.join(work, path)
        src = open(f).read()
        if src.count(old) != 1:
            print(f"NOT APPLIED  {name}"); continue
        open(f, "w").write(src.replace(old, new))
        out = ""
        if path.endswith("rv96_npu.v"):
            out += run("python3 ../scripts/make_npu_tb.py 200 >/dev/null && iverilog -g2012 -o npu ../rtl/rv96_npu.v tb_npu.v && vvp -n npu",
                       os.path.join(work, "fpga", "tb"))
        out += run("bash fpga/scripts/run_soc_sim.sh 3", work)
        ok = "RESULT: FAIL" in out or "RESULT: PASS" not in out
        caught += ok
        print(f"{'caught      ' if ok else 'NOT CAUGHT  '}{name}", flush=True)
    print(f"mutation test: {caught} / {len(MUTANTS) - first} caught (mutants {first + 1}..{len(MUTANTS)})")


if __name__ == "__main__":
    main()
