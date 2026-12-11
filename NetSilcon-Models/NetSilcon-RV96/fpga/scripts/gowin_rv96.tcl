# Gowin EDA batch build of NetSilcon-RV96:   gw_sh gowin_rv96.tcl   (run inside the project folder,
# with fw_b0.mem .. fw_b3.mem copied next to it, see run_board_test.bat)
# S = the fpga folder of this model; change it if the repository is somewhere else.
set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
set S [file normalize [file join [file dirname [info script]] ..]]
add_file $S/third_party/picorv32/picorv32.v
add_file $S/rtl/rv96_npu.v
add_file $S/rtl/rv96_soc.v
add_file $S/rtl/rv96_sdport.v
add_file $S/../sdram/rtl/rv96_sdram.v
add_file $S/board/ns_uart.v
add_file $S/board/tangnano20k_rv96.v
add_file $S/board/tangnano20k_rv96.cst
add_file $S/board/tangnano20k.sdc
set_option -top_module tangnano20k_rv96
set_option -output_base_name rv96
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
# default placement failed to route with the SDRAM port (DesRoute, 10 Dec 2026); option 1 routes
set_option -place_option 1
run all
