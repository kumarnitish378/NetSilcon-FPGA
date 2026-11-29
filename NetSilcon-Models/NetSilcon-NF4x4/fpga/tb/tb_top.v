// =============================================================================
// tb_top : the Tang Nano 20K top over the real UART path (bit time shortened to
//   16 clocks for simulation speed; the board build uses 234 = 115200 baud at 27 MHz)
//   1. A5 inference with the built-in model (motor_fault), C5 -> built-in CRC, source 0
//   2. C3 upload of the "skip" network -> 3C 00 crc, then A5 vectors of skip, C5 -> source 1
//   3. C3 upload with a wrong CRC -> 3C 01, skip still answers correctly
//   4. C7 -> 7C
// =============================================================================
`timescale 1ns/1ps
module tb_top;
    `include "tb_counts.vh"
    `include "nf_builtin_crc.vh"
    reg clk = 0;
    always #18.518 clk = ~clk;
    localparam BIT = 16;

    reg rx = 1'b1; wire tx; wire [5:0] leds;
    tangnano20k_nf #(.CLKS_PER_BIT(BIT), .TIMEOUT(200000)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .leds(leds));

    reg [7:0]   img  [0:N_IMG_BYTES-1];
    reg [255:0] vec  [0:N_VEC-1];
    reg [39:0]  plan [0:N_PLAN-1];
    reg [7:0]   got  [0:63];
    integer nrx = 0, errors = 0, i, j, b, k, kk, base, checks = 0;

    task send(input [7:0] v);
        begin
            rx = 0; repeat (BIT) @(posedge clk);
            for (b = 0; b < 8; b = b + 1) begin rx = v[b]; repeat (BIT) @(posedge clk); end
            rx = 1; repeat (BIT) @(posedge clk);
        end
    endtask
    reg [7:0] r;
    initial forever begin
        @(negedge tx); repeat (BIT + BIT / 2) @(posedge clk);
        for (kk = 0; kk < 8; kk = kk + 1) begin r[kk] = tx; repeat (BIT) @(posedge clk); end
        got[nrx] = r; nrx = nrx + 1;
    end
    task wait_reply(input integer n);
        begin
            i = 0;
            while (nrx < n && i < 400000) begin @(posedge clk); i = i + 1; end
            repeat (BIT * 4) @(posedge clk);
        end
    endtask
    task check(input [7:0] exp, input integer idx, input [8*16-1:0] what);
        begin
            checks = checks + 1;
            if (got[idx] !== exp) begin errors = errors + 1; $display("MISMATCH %0s byte %0d got %h exp %h", what, idx, got[idx], exp); end
        end
    endtask
    task infer(input integer v);
        begin
            nrx = 0; send(8'hA5);
            for (j = 0; j < 16; j = j + 1) send(vec[v][j*8 +: 8]);
            wait_reply(19);
            check(8'h5A, 0, "A5 header");
            for (j = 0; j < 16; j = j + 1) check(vec[v][128 + j*8 +: 8], 1 + j, "A5 y");
        end
    endtask
    task upload(input integer idx, input integer corrupt);
        begin
            nrx = 0; send(8'hC3);
            for (j = 0; j < IMG_STRIDE; j = j + 1)
                send((corrupt && j == IMG_STRIDE - 1) ? img[idx*IMG_STRIDE + j] ^ 8'h01 : img[idx*IMG_STRIDE + j]);
            wait_reply(6);
            check(8'h3C, 0, "C3 header"); check(corrupt ? 8'h01 : 8'h00, 1, "C3 status");
            for (j = 0; j < 4; j = j + 1) check(img[idx*IMG_STRIDE + IMG_STRIDE - 4 + j], 2 + j, "C3 crc");
        end
    endtask
    task which(input [31:0] crc, input [7:0] src);
        begin
            nrx = 0; send(8'hC5); wait_reply(6);
            check(8'h5C, 0, "C5 header");
            for (j = 0; j < 4; j = j + 1) check(crc[j*8 +: 8], 1 + j, "C5 crc");
            check(src, 5, "C5 source");
        end
    endtask

    initial begin
        $readmemh("tb_images.mem", img); $readmemh("tb_vec.mem", vec); $readmemh("tb_plan.mem", plan);
        repeat (50) @(posedge clk);
        for (k = 0; k < 3; k = k + 1) infer(k);                         // built-in motor_fault
        which(BUILTIN_CRC, 8'd0);
        upload(5, 0);                                                    // skip network
        base = plan[10][31:16];                                          // skip vectors
        for (k = 0; k < 5; k = k + 1) infer(base + k);
        which({img[5*IMG_STRIDE+IMG_STRIDE-1], img[5*IMG_STRIDE+IMG_STRIDE-2], img[5*IMG_STRIDE+IMG_STRIDE-3], img[5*IMG_STRIDE+IMG_STRIDE-4]}, 8'd1);
        upload(6, 1);                                                    // wrong CRC: refused
        for (k = 5; k < 8; k = k + 1) infer(base + k);                   // skip still runs
        nrx = 0; send(8'hC7); wait_reply(1); check(8'h7C, 0, "C7");
        if (checks != 11 * 17 + 2 * 6 + 2 * 6 + 1) begin errors = errors + 1; $display("WRONG NUMBER OF CHECKS %0d", checks); end
        $display(">> built-in model, C5, upload skip, 5 inferences, C5, refused upload, 3 inferences, C7");
        $display("RESULT top uart checks=%0d mismatches=%0d %s", checks, errors, errors == 0 ? "PASS" : "FAIL");
        $finish;
    end
endmodule
