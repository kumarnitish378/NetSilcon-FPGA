# Gowin EDA batch build (gw_sh build.tcl). Set S to this fpga/ folder on your machine.
set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
set S C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-LGNs/fpga
add_file $S/board/ns_uart.v
add_file $S/board/tangnano20k_lgn.v
add_file $S/exp01_w180/netsilcon_6x4_lgn_exp01_w180.v
add_file $S/exp01_w360/netsilcon_6x4_lgn_exp01_w360.v
add_file $S/exp01_w720/netsilcon_6x4_lgn_exp01_w720.v
add_file $S/exp01_w1440/netsilcon_6x4_lgn_exp01_w1440.v
add_file $S/board/tangnano20k_lgn.cst
add_file $S/board/tangnano20k.sdc
set_option -top_module tangnano20k_lgn
set_option -output_base_name lgn
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
