// golden-vector testbench for rover_opnet (generated)
`timescale 1ns/1ps
module tb_rover_opnet;
  reg clk = 0;
  reg [143:0] mem [0:20999];
  reg signed [7:0] x0;
  reg signed [7:0] x1;
  reg signed [7:0] x2;
  reg signed [7:0] x3;
  reg signed [7:0] x4;
  reg signed [7:0] x5;
  reg signed [7:0] x6;
  reg signed [7:0] x7;
  reg signed [7:0] x8;
  reg signed [7:0] x9;
  reg signed [7:0] x10;
  reg signed [7:0] x11;
  reg signed [7:0] x12;
  reg signed [7:0] x13;
  reg signed [7:0] x14;
  reg signed [7:0] x15;
  wire signed [7:0] y0;
  wire signed [7:0] y1;
  rover_opnet dut (clk, x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15, y0, y1);
  integer i, bad;
  reg signed [7:0] e;
  initial begin
    $readmemh("rover_opnet_vectors.hex", mem);
    bad = 0;
    for (i = 0; i < 21000; i = i + 1) begin
      x0 = mem[i][143:136];
      x1 = mem[i][135:128];
      x2 = mem[i][127:120];
      x3 = mem[i][119:112];
      x4 = mem[i][111:104];
      x5 = mem[i][103:96];
      x6 = mem[i][95:88];
      x7 = mem[i][87:80];
      x8 = mem[i][79:72];
      x9 = mem[i][71:64];
      x10 = mem[i][63:56];
      x11 = mem[i][55:48];
      x12 = mem[i][47:40];
      x13 = mem[i][39:32];
      x14 = mem[i][31:24];
      x15 = mem[i][23:16];
      #5 clk = 1; #5 clk = 0;
      e = mem[i][15:8];
      if (y0 !== e) begin bad = bad + 1; if (bad < 5) $display("vector %0d output 0: got %0d expected %0d", i, y0, e); end
      e = mem[i][7:0];
      if (y1 !== e) begin bad = bad + 1; if (bad < 5) $display("vector %0d output 1: got %0d expected %0d", i, y1, e); end
    end
    $display("rover_opnet: %0d vectors, %0d output mismatches", 21000, bad);
    $display("RESULT: %s", bad == 0 ? "PASS" : "FAIL");
    $finish;
  end
endmodule
