// =============================================================================
// Model-update testbench: plays the PC, talks UART to the real board top.
//   1. Info -> built-in model.  motor_diag vectors bit-exact.
//   2. Upload greenhouse with a WRONG CRC -> rejected, motor model still runs.
//   3. Upload greenhouse correctly -> accepted, CRC reported, greenhouse vectors
//      bit-exact (new weights, biases AND new shifts are in use).
//   4. Interrupted upload (half the bytes, then silence) -> timeout, greenhouse kept.
//   5. Upload the motor model again -> motor vectors bit-exact again.
// =============================================================================
`timescale 1ns/1ps
module tb_load;
    localparam BIT = 234, NV = 16, IMGN = 275;

    reg clk = 0;  always #18.5185 clk = ~clk;   // 27 MHz
    reg rx = 1;
    wire tx;
    wire [5:0] leds;
    tangnano20k_uart #(.CLKS_PER_BIT(BIT), .TIMEOUT(20000)) dut (
        .clk(clk), .btn_s1(1'b0), .uart_rx(rx), .uart_tx(tx), .leds(leds));
    `include "uart_tasks.vh"

    reg [7:0]  img_m [0:IMGN-1], img_g [0:IMGN-1];
    reg [63:0] tin_m [0:575], tin_g [0:575], tout_m[0:575], tout_g[0:575];

    reg [7:0] q0, q1, q2, q3, q4;
    task recv5; begin recv_byte(q0); recv_byte(q1); recv_byte(q2); recv_byte(q3); recv_byte(q4); end endtask
    integer fails = 0, k, bad;

    task info(input [7:0] exp_src, input [15:0] exp_crc, input [255:0] what);
        begin
            fork send_byte(8'hC5); recv5; join
            $display("  info: header %h  crc %h%h  source %0d  loads %0d   (%0s)", q0, q2, q1, q3, q4, what);
            if (q0 !== 8'h5C || q3 !== exp_src || {q2, q1} !== exp_crc) begin fails = fails + 1; $display("  ^^ FAIL"); end
        end
    endtask

    // which: 0 = motor, 1 = greenhouse, 2 = greenhouse with corrupted CRC, 3 = greenhouse cut short
    task upload(input integer which, input [7:0] exp_status);
        integer i, last;
        begin
            last = (which == 3) ? 130 : IMGN;
            fork
                begin
                    send_byte(8'hC3);
                    for (i = 0; i < last; i = i + 1)
                        if (which == 0) send_byte(img_m[i]);
                        else if (which == 2 && i == IMGN-1) send_byte(img_g[i] ^ 8'h01);
                        else send_byte(img_g[i]);
                end
                recv5;
            join
            $display("  load reply: header %h  status %0d  crc %h%h  loads %0d", q0, q1, q3, q2, q4);
            if (q0 !== 8'h3C || q1 !== exp_status) begin fails = fails + 1; $display("  ^^ FAIL"); end
        end
    endtask

    task run_vectors(input integer which, input [255:0] what);
        begin
            bad = 0;
            for (k = 0; k < NV; k = k + 1) begin
                infer((which == 0) ? tin_m[k] : tin_g[k]);
                if (ry(0) !== ((which == 0) ? tout_m[k] : tout_g[k]) || r[10] !== 8'd21) bad = bad + 1;
            end
            $display("  %0d %0s vectors: %0d mismatches", NV, what, bad);
            if (bad) fails = fails + 1;
        end
    endtask

    initial begin
        $readmemh("motor_diag_image.mem", img_m); $readmemh("greenhouse_image.mem", img_g);
        $readmemh("motor_diag_tin.mem", tin_m);   $readmemh("motor_diag_tout.mem", tout_m);
        $readmemh("greenhouse_tin.mem", tin_g);   $readmemh("greenhouse_tout.mem", tout_g);
        repeat (50) @(posedge clk);

        $display("1. Power-up");
        info(0, 16'h0000, "built-in");
        run_vectors(0, "motor_diag");

        $display("2. Upload greenhouse with a corrupted CRC");
        upload(2, 1);
        info(0, 16'h0000, "must still be built-in");
        run_vectors(0, "motor_diag");

        $display("3. Upload greenhouse");
        upload(1, 0);
        info(1, {img_g[IMGN-2], img_g[IMGN-1]}, "greenhouse");
        $display("  LED5 (uploaded model) : %0s", leds[5] ? "off" : "on");
        if (leds[5]) fails = fails + 1;
        run_vectors(1, "greenhouse");

        $display("4. Interrupted upload (130 of 275 bytes, then silence)");
        upload(3, 2);
        run_vectors(1, "greenhouse (kept)");

        $display("5. Upload the motor model again");
        upload(0, 0);
        info(1, {img_m[IMGN-2], img_m[IMGN-1]}, "motor_diag, uploaded");
        run_vectors(0, "motor_diag");

        if (fails == 0) $display("RESULT: PASS - model update over UART works, bad uploads never touch the running model");
        else            $display("RESULT: FAIL (%0d checks failed)", fails);
        $finish;
    end
endmodule
