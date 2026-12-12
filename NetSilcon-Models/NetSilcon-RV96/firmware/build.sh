#!/bin/bash
# Build the RV96 firmware with clang (RV32I, software multiply / divide in softmul.c) and split it into the 4 byte-lane RAM images.
# Output: fpga/fw/fw_b0.mem .. fw_b3.mem (read by rv96_soc.v), firmware/fw.elf, fw.lst
set -e
cd "$(dirname "$0")"
clang --target=riscv32-unknown-elf -march=rv32i -mabi=ilp32 -Os -ffreestanding -fno-builtin \
      -nostdlib -mno-relax -fuse-ld=lld -Wl,-T,link.ld -Wall -Wextra -o fw.elf start.S main.c softmul.c
llvm-objdump -d fw.elf > fw.lst
if grep -qE '\s(mul|mulh|mulhu|div|divu|rem|remu)\s' fw.lst; then echo "multiply/divide instruction found" >&2; exit 1; fi
llvm-objcopy -O binary fw.elf fw.bin
python3 - <<'PY'
import os
b = open("fw.bin", "rb").read()
end = int(os.popen("llvm-nm fw.elf | grep __fw_end").read().split()[0], 16)
assert len(b) <= 32768 and end <= 32768 - 2048, f"firmware {end} bytes leaves too little stack"
b = b + bytes(32768 - len(b))
for g in range(4):
    with open(f"../fpga/fw/fw_b{g}.mem", "w") as f:
        f.writelines(f"{b[4*i+g]:02x}\n" for i in range(8192))
print(f"firmware: {len(open('fw.bin','rb').read())} bytes code+data, {end} bytes with .bss, of 32768")
PY
