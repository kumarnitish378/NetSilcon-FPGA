# Gowin EDA reports (30 Nov 2026)

Built in batch mode with Gowin EDA V1.9.11.03 Education (`IDE\bin\gw_sh.exe <file>.tcl`), device
GW2AR-LV18QN88C8/I7 (version C), default Verilog mode, `.mem` files copied next to the tcl file.
The `.tcl` files are the exact scripts used; their source paths point at the test folder on the build
laptop (`C:/Users/nitis/Downloads/NetSilcon-6x4/boardtest/...`), so change them for another machine.
Files: `*.rpt.txt` resources, `*.tr` timing. Programmed with `Programmer\bin\programmer_cli.exe
--device GW2AR-18C --run 2 --fsFile <file>.fs` (SRAM, lost at power-off).

Note: the open-source bitstreams (apycula `gowin_pack`) were refused by Gowin's programmer
("Error: Error found!" after 100 %), so every board result here comes from a Gowin EDA bitstream.
