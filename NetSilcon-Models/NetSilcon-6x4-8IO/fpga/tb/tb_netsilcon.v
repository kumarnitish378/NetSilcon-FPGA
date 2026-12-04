// =============================================================================
// Testbench: streams every golden vector into NetSilcon-6x4-8IO at full rate,
// compares all 8 outputs and the class decision with the Python integer model,
// bit for bit. Then tests the model-update port (one bias, one shift).
//   iverilog -P tb_netsilcon.P1=4 -P tb_netsilcon.P=3   (board mode, default)
// =============================================================================
`timescale 1ns/1ps
module tb_netsilcon;
    parameter P1 = 4;
    parameter P  = 3;
    `include "num_vectors.vh"
    localparam GAP = (P1 > P) ? P1 : P;          // clocks between inputs at full rate

    reg         clk = 0;
    reg         in_valid = 0;
    reg  [63:0] x_in = 0;
    wire        out_valid;
    wire [63:0] y_out;
    wire [2:0]  cls;
    reg         param_we = 0;
    reg  [7:0]  param_addr = 0;
    reg  [15:0] param_data = 0;

    netsilcon_top #(.P1(P1), .P(P)) dut (
        .clk(clk), .in_valid(in_valid), .x_in(x_in),
        .out_valid(out_valid), .y_out(y_out), .cls(cls),
        .param_we(param_we), .param_addr(param_addr), .param_data(param_data));

    always #5 clk = ~clk;

    reg [63:0] vin  [0:NUM_VECTORS-1];
    reg [63:0] vout [0:NUM_VECTORS-1];
    reg [3:0]  vcls [0:NUM_VECTORS-1];
    integer sent = 0, got = 0, errors = 0, cls_err = 0;
    integer first_in_cycle = -1, first_out_cycle = -1, cycle = 0;
    always @(posedge clk) cycle <= cycle + 1;

    always @(posedge clk) begin
        if (out_valid && got < NUM_VECTORS) begin
            if (first_out_cycle < 0) first_out_cycle = cycle;
            if (y_out !== vout[got]) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("MISMATCH vector %0d: got y=%h  expected %h", got, y_out, vout[got]);
            end
            if (cls !== vcls[got][2:0]) cls_err = cls_err + 1;
            got = got + 1;
        end
    end

    integer n;
    reg [63:0] before;
    reg ok_bias, ok_shift, ok_tie;
    task run_one(input [63:0] x);
        begin
            @(negedge clk) begin in_valid = 1; x_in = x; end
            @(negedge clk) in_valid = 0;
            repeat (30) @(posedge clk);
        end
    endtask
    task write(input [7:0] a, input [15:0] d);
        begin
            @(negedge clk) begin param_we = 1; param_addr = a; param_data = d; end
            @(negedge clk) param_we = 0;
        end
    endtask

    initial begin
        $readmemh("test_in.mem",  vin);
        $readmemh("test_out.mem", vout);
        $readmemh("test_cls.mem", vcls);
        $display("NetSilcon-6x4-8IO testbench (L1 PHASES=%0d, L2..L5 PHASES=%0d): %0d golden vectors", P1, P, NUM_VECTORS);
        repeat (3) @(posedge clk);
        for (n = 0; n < NUM_VECTORS; n = n + 1) begin
            @(negedge clk);
            in_valid = 1; x_in = vin[n];
            if (n == 0) first_in_cycle = cycle;
            // x is only promised to be valid in the in_valid clock: scramble it afterwards
            repeat (GAP - 1) @(negedge clk) begin in_valid = 0; x_in = {$random, $random}; end
        end
        @(negedge clk) in_valid = 0;
        repeat (40) @(posedge clk);

        $display("------------------------------------------------------------");
        $display("Vectors checked   : %0d", got);
        $display("Mismatches        : %0d (all 8 outputs compared)", errors);
        $display("Class errors      : %0d", cls_err);
        $display("Latency           : %0d clocks", first_out_cycle - first_in_cycle);
        $display("Throughput        : 1 inference every %0d clock(s)", GAP);

        // ---- update port: bias of output y7 (address 204+31) to +32767 -> y7 = 127, class 7
        run_one(vin[0]); before = y_out;
        write(8'd235, 16'h7FFF);
        run_one(vin[0]);
        ok_bias = (y_out[63:56] == 8'h7f) && (cls == 3'd7);
        $display("Update port, bias : y7 %h -> %h, class %0d -> %0s", before[63:56], y_out[63:56], cls, ok_bias ? "OK" : "FAILED");
        // ---- tie: y2 also saturates at 127 -> the chip must report the FIRST largest output (class 2)
        write(8'd230, 16'h7FFF);
        run_one(vin[0]);
        ok_tie = (y_out[23:16] == 8'h7f) && (y_out[63:56] == 8'h7f) && (cls == 3'd2);
        $display("Tie y2 = y7 = 127 : class %0d -> %0s", cls, ok_tie ? "OK" : "FAILED");
        // ---- update port: output-layer shift (address 240) to 15 -> every output collapses to 0 or 1
        write(8'd240, 16'd15);
        run_one(vin[0]);
        ok_shift = (y_out[63:56] == 8'd1) && (y_out[23:16] == 8'd1);   // (32767 + small) >> 15 = 1
        for (n = 0; n < 7; n = n + 1)                    // every other output rounds to 0 or -1
            if (n != 2 && y_out[n*8 +: 8] != 8'h00 && y_out[n*8 +: 8] != 8'hff) ok_shift = 0;
        $display("Update port, shift: y = %h -> %0s", y_out, ok_shift ? "OK" : "FAILED");

        if (errors == 0 && cls_err == 0 && got == NUM_VECTORS && ok_bias && ok_tie && ok_shift)
            $display("RESULT: PASS - hardware matches the Python int8 model bit for bit");
        else
            $display("RESULT: FAIL");
        $finish;
    end
endmodule
