set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/rtl/nn_layer.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/rtl/netsilcon_top.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/board/ns_uart.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/board/ns_loader.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/board/tangnano20k_uart.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/board/tangnano20k_uart.cst
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/board/tangnano20k.sdc
set_option -top_module tangnano20k_uart
set_option -include_path C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-6x4-8IO/fpga/gen
set_option -output_base_name 8io_uart
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
