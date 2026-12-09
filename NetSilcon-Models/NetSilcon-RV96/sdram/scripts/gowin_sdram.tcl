# Gowin EDA batch build of the SDRAM step-1 test (run inside the project folder). S = this model's fpga folder.
set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
set S [file normalize [file join [file dirname [info script]] ..]]
add_file $S/rtl/rv96_sdram.v
add_file $S/rtl/tangnano20k_sdram.v
add_file $S/../fpga/board/ns_uart.v
add_file $S/../fpga/board/tangnano20k_rv96.cst
add_file $S/../fpga/board/tangnano20k.sdc
set_option -top_module tangnano20k_sdram
set_option -output_base_name sdram
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
