/* NetSilcon-RV96: everything in the 16 KB RAM at 0 (the bitstream preloads it) */
MEMORY { RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 32K }
SECTIONS {
    .text : { *(.text.start) *(.text*) } > RAM
    .rodata : { *(.rodata*) *(.srodata*) } > RAM
    .data : { *(.data*) *(.sdata*) } > RAM
    .bss (NOLOAD) : { . = ALIGN(4); __bss_start = .; *(.bss*) *(.sbss*) *(COMMON) . = ALIGN(4); __bss_end = .; } > RAM
    __fw_end = .;
}
