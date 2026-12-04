// =============================================================================
// Testbench for the live-UART top: acts like the PC.
//  1. Sends golden vectors as 9-byte frames, decodes the 11-byte replies, checks all
//     8 outputs bit-exact, the class byte and the hardware latency (26 clocks).
//  2. Sends a stray byte + a half frame, waits for the timeout, then checks the
//     next frame still works (the receiver resynchronises).
// =============================================================================
`timescale 1ns/1ps
module tb_uart;
    `include "num_vectors.vh"
    localparam BIT = 234, NTEST = 24;

    reg clk = 0;  always #18.5185 clk = ~clk;   // 27 MHz
    reg rx = 1;
    wire tx;
    wire [5:0] leds;
    tangnano20k_uart #(.CLKS_PER_BIT(BIT), .TIMEOUT(20000)) dut (
        .clk(clk), .btn_s1(1'b0), .uart_rx(rx), .uart_tx(tx), .leds(leds));
    `include "uart_tasks.vh"

    reg [63:0] vin  [0:NUM_VECTORS-1];
    reg [63:0] vout [0:NUM_VECTORS-1];
    reg [3:0]  vcls [0:NUM_VECTORS-1];
    integer n, errors = 0, lat_bad = 0, cls_bad = 0;

    task frame_and_check(input integer k);
        begin
            infer(vin[k]);
            if (r[0] !== 8'h5A || ry(0) !== vout[k]) begin
                errors = errors + 1;
                $display("MISMATCH vector %0d: header %h y=%h expected %h", k, r[0], ry(0), vout[k]);
            end
            if (r[9] !== {4'd0, vcls[k]}) cls_bad = cls_bad + 1;
            if (r[10] != 8'd26) lat_bad = lat_bad + 1;
        end
    endtask

    initial begin
        $readmemh("test_in.mem",  vin);
        $readmemh("test_out.mem", vout);
        $readmemh("test_cls.mem", vcls);
        repeat (50) @(posedge clk);
        for (n = 0; n < NTEST; n = n + 1) frame_and_check(n);
        $display("Frames checked      : %0d", NTEST);
        $display("Output mismatches   : %0d (8 outputs per frame)", errors);
        $display("Class-byte errors   : %0d", cls_bad);
        $display("Latency reported    : %0d clocks (wrong on %0d frames)", r[10], lat_bad);
        $display("LED2..4 (class bits): %0d%0d%0d, last class %0d", ~leds[4], ~leds[3], ~leds[2], r[9]);

        send_byte(8'h33);                                       // stray byte
        send_byte(8'hA5); send_byte(8'h10); send_byte(8'h20);   // half frame
        repeat (25000) @(posedge clk);
        frame_and_check(NTEST);
        $display("Resync after junk   : %0s", (errors == 0) ? "OK" : "FAILED");
        if (errors == 0 && cls_bad == 0 && lat_bad == 0 && {~leds[4], ~leds[3], ~leds[2]} == r[9][2:0])
            $display("RESULT: PASS - live UART inference matches the Python int8 model");
        else
            $display("RESULT: FAIL");
        $finish;
    end
    initial begin #2_000_000_000; $display("TIMEOUT"); $finish; end
endmodule
