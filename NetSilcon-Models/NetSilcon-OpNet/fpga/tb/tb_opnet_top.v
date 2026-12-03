`timescale 1ns/1ps
module tb_opnet_top;
  localparam CPB = 8;                 // fast UART for simulation
  reg clk = 0; always #5 clk = ~clk;
  reg rx = 1; wire tx; wire [5:0] leds;
  tangnano20k_opnet #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .leds(leds));
  reg [7:0] fr [0:11399]; reg [7:0] ex [0:2999];
  task send(input [7:0] b); integer j; begin
    rx = 0; repeat (CPB) @(posedge clk);
    for (j = 0; j < 8; j = j + 1) begin rx = b[j]; repeat (CPB) @(posedge clk); end
    rx = 1; repeat (CPB) @(posedge clk); end endtask
  task recv(output [7:0] b); integer j; begin
    @(negedge tx); repeat (CPB + CPB / 2) @(posedge clk);
    for (j = 0; j < 8; j = j + 1) begin b[j] = tx; repeat (CPB) @(posedge clk); end end endtask
  integer f, i, i1, i2, bad; reg [7:0] b;
  initial begin
    $readmemh("opnet_top_frames.hex", fr); $readmemh("opnet_top_expect.hex", ex);
    bad = 0; repeat (20) @(posedge clk);
    send(8'hE5); recv(b); if (b !== 8'hE6) bad = bad + 1;
    for (i = 0; i < 10; i = i + 1) begin recv(b); if (b !== info_exp(i)) bad = bad + 1; end
    for (f = 0; f < 600; f = f + 1) begin
      fork
        begin for (i1 = 0; i1 < 19; i1 = i1 + 1) send(fr[f * 19 + i1]); end
        begin for (i2 = 0; i2 < 5; i2 = i2 + 1) begin recv(b); if (b !== ex[f * 5 + i2]) begin bad = bad + 1;
          if (bad < 6) $display("frame %0d byte %0d: got %h expected %h", f, i2, b, ex[f * 5 + i2]); end end end
      join
    end
    fork begin send(8'he1); send(8'h00); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h01); send(8'h55); end
         begin recv(b); if (b !== 8'hE3) begin bad = bad + 1; $display("bad checksum not refused: %h", b); end end join
    $display("top: 600 UART frames (2 equations) + info + bad-checksum frame, %0d errors", bad);
    $display("RESULT: %s", bad == 0 ? "PASS" : "FAIL");
    $finish;
  end
  function [7:0] info_exp(input integer i);
    case (i)
      0: info_exp = 8'd2;
      1: info_exp = 8'd6;
      2: info_exp = 8'd2;
      3: info_exp = 8'd22;
      4: info_exp = 8'd0;
      5: info_exp = 8'd16;
      6: info_exp = 8'd2;
      7: info_exp = 8'd39;
      8: info_exp = 8'd0;
      9: info_exp = 8'd89;
      default: info_exp = 0;
    endcase
  endfunction
endmodule
