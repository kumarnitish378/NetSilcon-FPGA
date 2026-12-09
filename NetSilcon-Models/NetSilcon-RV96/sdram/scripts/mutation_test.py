"""SDRAM step 1 mutation test: one deliberate bug at a time; the simulation must fail.
usage: python3 sdram/scripts/mutation_test.py"""
import os, shutil, subprocess
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))  # NetSilcon-RV96/
C = "sdram/rtl/rv96_sdram.v"
T = "sdram/rtl/tangnano20k_sdram.v"
MUTANTS = [
    ("no refresh", C, "parameter REFRESH_EVERY = 384", "parameter REFRESH_EVERY = 60000"),
    ("refresh too rare (every 600 clocks)", C, "parameter REFRESH_EVERY = 384", "parameter REFRESH_EVERY = 600"),
    ("read word captured one clock early", C, "localparam RD_W0  = RD_CMD + 16'd3;", "localparam RD_W0  = RD_CMD + 16'd2;"),
    ("read word captured one clock late", C, "localparam RD_W0  = RD_CMD + 16'd3;", "localparam RD_W0  = RD_CMD + 16'd4;"),
    ("CAS latency 3 in the mode register", C, "3'b000, 3'b010, 1'b0, 3'b011}", "3'b000, 3'b011, 1'b0, 3'b011}"),
    ("no auto-precharge", C, "sd_addr <= {1'b1, 2'b00, b[6:2], 3'b000};  // A10", "sd_addr <= {1'b0, 2'b00, b[6:2], 3'b000};  // A10"),
    ("write recovery cut short", C, "if (cyc == 16'd12) begin st <= S_IDLE; ready <= 1'b1; end\n        end\n        S_READ",
     "if (cyc == 16'd9) begin st <= S_IDLE; ready <= 1'b1; end\n        end\n        S_READ"),
    ("read uses the wrong bank bits", C, "cmd(C_RD); sd_ba <= b[1:0];", "cmd(C_RD); sd_ba <= b[2:1];"),
    ("write data one word late", T, "wire [20:0] wa = {baddr, wword};", "wire [20:0] wa = {baddr, wword - 3'd1};"),
    ("refresh while a bank is still precharging", C, "if (cyc == 16'd3) begin st <= S_IDLE; ready <= 1'b1; end",
     "if (cyc == 16'd0) begin st <= S_IDLE; ready <= 1'b1; end"),
]


def main():
    caught = 0
    for name, path, old, new in MUTANTS:
        work = "/tmp/sdram_mut/NetSilcon-RV96"
        shutil.rmtree("/tmp/sdram_mut", ignore_errors=True)
        shutil.copytree(ROOT, work, ignore=shutil.ignore_patterns("results", "docs", "build", "obj", "*.mem"))
        f = os.path.join(work, path)
        src = open(f).read()
        if src.count(old) != 1:
            print(f"NOT APPLIED  {name}"); continue
        open(f, "w").write(src.replace(old, new))
        r = subprocess.run("bash sdram/scripts/run_sdram_sim.sh", cwd=work, shell=True, capture_output=True, text=True, timeout=1800)
        out = r.stdout + r.stderr
        ok = "RESULT: PASS" not in out
        caught += ok
        print(f"{'caught      ' if ok else 'NOT CAUGHT  '}{name}", flush=True)
    print(f"mutation test: {caught} / {len(MUTANTS)} caught")


if __name__ == "__main__":
    main()
