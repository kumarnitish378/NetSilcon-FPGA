set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/rtl/nslm_requant.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/rtl/nslm_mem.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/rtl/nslm_engine.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/rtl/nslm_core.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/board/ns_uart.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/board/tangnano20k_lm.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/board/tangnano20k_lm.cst
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/board/tangnano20k.sdc
set_option -top_module tangnano20k_lm
set_option -include_path C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-LM-0/fpga/gen
set_option -output_base_name lm0
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
