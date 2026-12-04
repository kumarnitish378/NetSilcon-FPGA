# Gowin EDA batch build of the loadable equation engine:  gw_sh gowin_opengine.tcl
set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
set S C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/opnet/NetSilcon-Models/NetSilcon-OpNet/fpga
add_file $S/engine/opnet_engine.v
add_file $S/engine/ns_uart.v
add_file $S/engine/tangnano20k_opengine.v
add_file $S/board/tangnano20k_opnet.cst
add_file $S/board/tangnano20k.sdc
set_option -top_module tangnano20k_opengine
set_option -output_base_name opengine
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
