// golden-vector testbench for drive_opnet (generated)
`timescale 1ns/1ps
module tb_drive_opnet;
  reg clk = 0;
  reg [63:0] mem [0:20999];
  reg signed [7:0] x0;
  reg signed [7:0] x1;
  reg signed [7:0] x2;
  reg signed [7:0] x3;
  reg signed [7:0] x4;
  reg signed [7:0] x5;
  wire signed [7:0] y0;
  wire signed [7:0] y1;
  drive_opnet dut (clk, x0, x1, x2, x3, x4, x5, y0, y1);
  integer i, bad;
  reg signed [7:0] e;
  initial begin
    $readmemh("drive_opnet_vectors.hex", mem);
    bad = 0;
    for (i = 0; i < 21000; i = i + 1) begin
      x0 = mem[i][63:56];
      x1 = mem[i][55:48];
      x2 = mem[i][47:40];
      x3 = mem[i][39:32];
      x4 = mem[i][31:24];
      x5 = mem[i][23:16];
      #5 clk = 1; #5 clk = 0;
      e = mem[i][15:8];
      if (y0 !== e) begin bad = bad + 1; if (bad < 5) $display("vector %0d output 0: got %0d expected %0d", i, y0, e); end
      e = mem[i][7:0];
      if (y1 !== e) begin bad = bad + 1; if (bad < 5) $display("vector %0d output 1: got %0d expected %0d", i, y1, e); end
    end
    $display("drive_opnet: %0d vectors, %0d output mismatches", 21000, bad);
    $display("RESULT: %s", bad == 0 ? "PASS" : "FAIL");
    $finish;
  end
endmodule
