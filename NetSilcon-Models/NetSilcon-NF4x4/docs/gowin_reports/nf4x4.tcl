set_device -name GW2AR-18C -device_version C GW2AR-LV18QN88C8/I7
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/rtl/nf_requant.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/rtl/nf_block.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/rtl/nf_fabric.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/board/nf_loader.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/board/ns_uart.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/board/tangnano20k_nf.v
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/board/tangnano20k_nf.cst
add_file C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/board/tangnano20k.sdc
set_option -top_module tangnano20k_nf
set_option -include_path C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/NetSilcon-NF4x4/fpga/gen
set_option -output_base_name nf4x4
set_option -gen_text_timing_rpt 1
set_option -print_all_synthesis_warning 1
run all
