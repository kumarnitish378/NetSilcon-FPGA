// =============================================================================
// NetSilcon-RV96 on the Sipeed Tang Nano 20K: PicoRV32 controller + 96-lane NPU.
// UART 115200 over the on-board USB bridge (BL616). LEDs are active low:
//   LED0 model loaded, LED1 command running, LED2 NPU busy, LED5 heartbeat.
// The firmware images fw_b0.mem .. fw_b3.mem must be visible to synthesis
// (next to the Gowin project, see README).
// =============================================================================
module tangnano20k_rv96 (
    input  wire       clk,          // 27 MHz
    input  wire       uart_rx,
    output wire       uart_tx,
    output wire [5:0] leds
);
    reg [7:0] por = 8'd0;           // power-on reset: hold the CPU for 255 clocks
    always @(posedge clk) if (!por[7]) por <= por + 8'd1;
    wire [5:0] fw_leds; wire busy;
    rv96_soc #(.CLKS_PER_BIT(234), .FW("fw")) soc (.clk(clk), .resetn(por[7]),
        .uart_rx(uart_rx), .uart_tx(uart_tx), .leds(fw_leds), .npu_busy(busy));
    reg [24:0] hb = 0;
    always @(posedge clk) hb <= hb + 25'd1;
    assign leds = ~{hb[24], 2'b00, busy, fw_leds[1:0]};
endmodule
