`timescale 1ns/1ps
// NPU alone: load random memories through the CPU ports, run random tiles,
// read every output byte back through the CPU port and compare with Python.
module tb_npu;
    `include "npu_n.vh"
    reg clk = 0; always #5 clk = ~clk;
    reg start = 0; reg [8:0] w_base = 0; reg [9:0] n_in = 0; reg [10:0] x_addr = 0, y_addr = 0;
    reg [6:0] n_out = 0; reg [4:0] shift = 0; reg relu = 0, keep = 0, no_drain = 0;
    reg c_act_we = 0; reg [10:0] c_act_addr = 0; reg [7:0] c_act_wdata = 0;
    reg c_w_we = 0; reg [4:0] c_w_bank = 0; reg [8:0] c_w_addr = 0; reg [31:0] c_w_wdata = 0;
    wire busy; wire [7:0] act_q;
    rv96_npu dut (.clk(clk), .start(start), .w_base(w_base), .n_in(n_in), .x_addr(x_addr),
        .y_addr(y_addr), .n_out(n_out), .shift(shift), .relu(relu), .keep(keep), .no_drain(no_drain), .busy(busy),
        .c_act_we(c_act_we), .c_act_addr(c_act_addr), .c_act_wdata(c_act_wdata), .act_q(act_q),
        .c_w_we(c_w_we), .c_w_bank(c_w_bank), .c_w_addr(c_w_addr), .c_w_wdata(c_w_wdata));

    reg [31:0] wmem [0:24*512-1];
    reg [7:0]  amem [0:2047];
    reg [55:0] tmem [0:N_TILES-1];
    reg [7:0]  emem [0:N_EXP-1];
    integer i, k, e = 0, errs = 0, cyc, cyc_err = 0;
    initial begin
        $readmemh("npu_w.mem", wmem); $readmemh("npu_act.mem", amem);
        $readmemh("npu_tiles.mem", tmem); $readmemh("npu_exp.mem", emem);
        for (i = 0; i < 24*512; i = i + 1) begin
            @(negedge clk); c_w_we = 1; c_w_bank = i / 512; c_w_addr = i % 512; c_w_wdata = wmem[i];
        end
        @(negedge clk); c_w_we = 0;
        for (i = 0; i < 2048; i = i + 1) begin
            @(negedge clk); c_act_we = 1; c_act_addr = i; c_act_wdata = amem[i];
        end
        @(negedge clk); c_act_we = 0;
        for (k = 0; k < N_TILES; k = k + 1) begin
            {no_drain, keep, relu, shift, n_out, y_addr, x_addr, n_in, w_base} = tmem[k];
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            // act RAM writes from the CPU must not matter while busy: drive junk. (Weight RAM writes
            // are allowed while busy since the SDRAM copy engine; the firmware keeps them off the tile's rows.)
            c_act_we = 1; c_act_addr = 11'h555; c_act_wdata = 8'hAA;
            cyc = 0;
            while (busy) begin @(negedge clk); cyc = cyc + 1; end
            c_act_we = 0; c_w_we = 0;
            if (cyc != n_in + 4 + (no_drain ? 0 : n_out + 3)) begin
                cyc_err = cyc_err + 1;
                if (cyc_err < 5) $display("tile %0d: %0d clocks, expected %0d", k, cyc, n_in + 4 + (no_drain ? 0 : n_out + 3));
            end
            if (!no_drain) for (i = 0; i < n_out; i = i + 1) begin
                @(negedge clk); c_act_addr = y_addr + i;
                @(negedge clk);
                if (act_q !== emem[e]) begin
                    errs = errs + 1;
                    if (errs < 10) $display("tile %0d lane %0d: got %02x expected %02x", k, i, act_q, emem[e]);
                end
                e = e + 1;
            end
        end
        $display("NPU: %0d tiles, %0d output bytes, %0d mismatches, %0d clock-count errors",
                 N_TILES, e, errs, cyc_err);
        if (errs == 0 && cyc_err == 0 && e == N_EXP) $display("RESULT: PASS"); else $display("RESULT: FAIL");
        $finish;
    end
endmodule
