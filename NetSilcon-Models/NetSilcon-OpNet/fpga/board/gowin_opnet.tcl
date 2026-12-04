# Gowin EDA batch build:  gw_sh gowin_opnet.tcl   (set S to this fpga/ folder on your machine)
set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
set S C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/opnet/NetSilcon-Models/NetSilcon-OpNet/fpga
add_file $S/gen/drive_opnet.v
add_file $S/gen/rover_opnet.v
add_file $S/board/ns_uart.v
add_file $S/board/tangnano20k_opnet.v
add_file $S/board/tangnano20k_opnet.cst
add_file $S/board/tangnano20k.sdc
set_option -top_module tangnano20k_opnet
set_option -output_base_name opnet
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
