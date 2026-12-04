`timescale 1ns/1ps
module tb_opengine;
  localparam CPB = 8;
  reg clk = 0; always #5 clk = ~clk;
  reg rx = 1; wire tx; wire [5:0] leds;
  tangnano20k_opengine #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .leds(leds));
  task send(input [7:0] d); integer j; begin
    rx = 0; repeat (CPB) @(posedge clk);
    for (j = 0; j < 8; j = j + 1) begin rx = d[j]; repeat (CPB) @(posedge clk); end
    rx = 1; repeat (CPB) @(posedge clk); end endtask
  task recv(output [7:0] d); integer j; begin
    @(negedge tx); repeat (CPB + CPB / 2) @(posedge clk);
    for (j = 0; j < 8; j = j + 1) begin d[j] = tx; repeat (CPB) @(posedge clk); end end endtask
  integer bad; reg [7:0] b;
  initial begin
    bad = 0; repeat (20) @(posedge clk);
    fork
      begin send(8'he5); end
      begin
        recv(b); if (b !== 8'he6) begin bad = bad + 1; if (bad < 8) $display("info byte 0: got %h expected e6", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 5: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 6: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 7: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 8: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 9: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 10: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 11: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 12: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 13: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 14: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 15: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 16: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 17: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 18: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 19: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 20: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 21: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 22: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 23: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 24: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 25: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 26: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 27: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 28: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 29: got %h expected 00", b); end
      end
    join
    fork
      begin send(8'hea); send(8'h00); send(8'h2b); send(8'h00); send(8'hb8); send(8'h2e); send(8'h60); send(8'h1e); send(8'h23); send(8'h50); send(8'h01); send(8'h00); send(8'h4d); send(8'h0e); send(8'h00); send(8'h21); send(8'h60); send(8'hf8); send(8'h5f); send(8'hf6); send(8'h22); send(8'h20); send(8'hf5); send(8'hbf); send(8'h1c); send(8'h86); send(8'h60); send(8'h01); send(8'h60); send(8'hfd); send(8'h7f); send(8'h0e); send(8'h23); send(8'hb0); send(8'h7d); send(8'hff); send(8'h3c); send(8'h46); send(8'h80); send(8'h21); send(8'h70); send(8'h0e); send(8'h40); send(8'h0e); send(8'h27); send(8'h30); send(8'h5a); send(8'h00); send(8'h00); send(8'h10); send(8'he0); send(8'h01); send(8'hf0); send(8'h01); send(8'h40); send(8'h06); send(8'h37); send(8'h30); send(8'hf8); send(8'h7f); send(8'hfc); send(8'h4d); send(8'he0); send(8'h02); send(8'h58); send(8'h19); send(8'h40); send(8'hfe); send(8'h32); send(8'h80); send(8'h03); send(8'h80); send(8'hac); send(8'h45); send(8'h00); send(8'h23); send(8'h78); send(8'he4); send(8'h7f); send(8'h16); send(8'h37); send(8'h20); send(8'h0c); send(8'h00); send(8'h1b); send(8'h25); send(8'h80); send(8'h43); send(8'h58); send(8'h34); send(8'h60); send(8'h1e); send(8'h23); send(8'h60); send(8'hfe); send(8'hff); send(8'h2c); send(8'h26); send(8'ha0); send(8'h23); send(8'h60); send(8'h1b); send(8'h40); send(8'h0e); send(8'h33); send(8'h40); send(8'h3a); send(8'hc0); send(8'h3c); send(8'h66); send(8'hc0); send(8'h23); send(8'he0); send(8'h0d); send(8'h20); send(8'hf6); send(8'h42); send(8'h00); send(8'h04); send(8'h80); send(8'h0c); send(8'h8e); send(8'h00); send(8'h44); send(8'ha8); send(8'hff); send(8'h5f); send(8'hf6); send(8'h16); send(8'hb0); send(8'h01); send(8'h80); send(8'hcc); send(8'h05); send(8'h60); send(8'h04); send(8'h88); send(8'hfc); send(8'h3f); send(8'hee); send(8'h42); send(8'h30); send(8'hf8); send(8'hff); send(8'h2c); send(8'h4e); send(8'h80); send(8'h04); send(8'h38); send(8'hf7); send(8'h7f); send(8'h16); send(8'h33); send(8'he0); send(8'h05); send(8'h80); send(8'hdc); send(8'h2d); send(8'h00); send(8'h45); send(8'he0); send(8'hfc); send(8'h1f); send(8'hc6); send(8'h36); send(8'h02); send(8'h0a); send(8'h00); send(8'hac); send(8'h65); send(8'h44); send(8'h05); send(8'h58); send(8'h01); send(8'he0); send(8'hb5); send(8'hd6); send(8'h51); send(8'haf); send(8'hff); send(8'hbb); send(8'he5); send(8'hc1); send(8'h25); send(8'hc0); send(8'hfc); send(8'hff); send(8'hc5); send(8'h72); send(8'hb1); send(8'h4d); send(8'hbf); send(8'h9b); send(8'h85); send(8'he1); send(8'h26); send(8'h10); send(8'h22); send(8'he0); send(8'hc5); send(8'h42); send(8'h52); send(8'hef); send(8'hbf); send(8'h8b); send(8'h05); send(8'h24); send(8'h47); send(8'h30); send(8'hfb); send(8'hdf); send(8'h95); send(8'hb2); send(8'h80); send(8'h16); send(8'hc0); send(8'h8b); send(8'h0d); send(8'h44); send(8'h27); send(8'h78); send(8'hde); send(8'h7f); send(8'h85); send(8'hc6); send(8'hf0); send(8'he1); send(8'hbf); send(8'h7b); send(8'h8d); send(8'he1); send(8'h27); send(8'h98); send(8'hfb); send(8'hdf); send(8'hb5); send(8'ha6); send(8'h62); send(8'h36); send(8'h40); send(8'hfb); send(8'he4); send(8'h47); send(8'h29); send(8'hc0); send(8'h0c); send(8'h40); send(8'he6); send(8'h52); send(8'h40); send(8'hd8); send(8'hff); send(8'h9b); send(8'h65); send(8'h21); send(8'h6a); send(8'h20); send(8'h05); send(8'h00); send(8'hde); send(8'h72); send(8'he1); send(8'h46); send(8'h80); send(8'h6b); send(8'h45); send(8'h87); send(8'h2a); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h20); send(8'hff); send(8'h3f); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hdc); send(8'h05); send(8'h00); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'hda); send(8'h2c); send(8'h00); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'hfa); send(8'h04); send(8'h01); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'hb9); send(8'hac); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h4b); send(8'h05); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h3b); send(8'h45); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h0a); send(8'hcd); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h1b); send(8'h4d); send(8'h09); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'ha0); send(8'h0f); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h1b); send(8'h05); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'hea); send(8'h84); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'hc5); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hbb); send(8'h8c); send(8'h04); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h1a); send(8'hed); send(8'h06); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h2b); send(8'h2d); send(8'h07); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h2b); send(8'h25); send(8'h0a); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h1a); send(8'h8d); send(8'h0a); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h20); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'he0); send(8'h6e); send(8'hfe); send(8'hae); send(8'h82); end
      begin
        recv(b); if (b !== 8'heb) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 0: got %h expected eb", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h6e) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 3: got %h expected 6e", b); end
        recv(b); if (b !== 8'hfe) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 4: got %h expected fe", b); end
        recv(b); if (b !== 8'hae) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 5: got %h expected ae", b); end
        recv(b); if (b !== 8'h82) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 6: got %h expected 82", b); end
        recv(b); if (b !== 8'h9c) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 7: got %h expected 9c", b); end
      end
    join
    fork
      begin send(8'hea); send(8'h01); send(8'h44); send(8'h00); send(8'h00); send(8'h17); send(8'h40); send(8'h0e); send(8'h43); send(8'h10); send(8'h44); send(8'h80); send(8'h1c); send(8'h86); send(8'h80); send(8'h42); send(8'h20); send(8'h00); send(8'h40); send(8'h85); send(8'ha2); send(8'h80); send(8'h1a); send(8'hc0); send(8'h1c); send(8'hce); send(8'h20); send(8'h63); send(8'hf0); send(8'h13); send(8'h40); send(8'h0e); send(8'h87); send(8'h00); send(8'h17); send(8'hc0); send(8'h3c); send(8'h06); send(8'h81); send(8'h03); send(8'h28); send(8'h0d); send(8'h00); send(8'hd6); send(8'h56); send(8'ha0); send(8'h22); send(8'h80); send(8'hbc); send(8'h65); send(8'h41); send(8'h44); send(8'h20); send(8'h0d); send(8'h40); send(8'h06); send(8'ha3); send(8'h30); send(8'hf0); send(8'hbf); send(8'h1c); send(8'h86); send(8'h60); send(8'h04); send(8'hf0); send(8'h0c); send(8'h60); send(8'hfe); send(8'h56); send(8'hd0); send(8'h00); send(8'hc0); send(8'hfc); send(8'had); send(8'hc0); send(8'h04); send(8'h00); send(8'h09); send(8'hc0); send(8'hbd); send(8'hc6); send(8'ha0); send(8'h1e); send(8'hc0); send(8'h3c); send(8'h06); send(8'h40); send(8'h05); send(8'h90); send(8'h00); send(8'h20); send(8'hd6); send(8'hb2); send(8'h70); send(8'h0a); send(8'h80); send(8'h1c); send(8'ha6); send(8'h60); send(8'h05); send(8'he0); send(8'hf8); send(8'h3f); send(8'hd6); send(8'h76); send(8'h80); send(8'he0); send(8'hbf); send(8'h0c); send(8'h26); send(8'h81); send(8'h45); send(8'he0); send(8'h06); send(8'h40); send(8'h0e); send(8'h63); send(8'h40); send(8'hf2); send(8'h7f); send(8'hcc); send(8'h25); send(8'ha1); send(8'h25); send(8'h90); send(8'hff); send(8'h5f); send(8'h06); send(8'hf3); send(8'h70); send(8'h0e); send(8'hc0); send(8'hbb); send(8'h2d); send(8'h81); send(8'h46); send(8'h68); send(8'hf8); send(8'h5f); send(8'hf6); send(8'h92); send(8'hf0); send(8'h05); send(8'h40); send(8'h2b); send(8'h2d); send(8'ha1); send(8'h46); send(8'h68); send(8'h18); send(8'h40); send(8'hfe); send(8'h66); send(8'h40); send(8'h57); send(8'h80); send(8'h1c); send(8'hc6); send(8'h60); send(8'h27); send(8'h70); send(8'hfe); send(8'h5f); send(8'h75); send(8'ha2); send(8'h00); send(8'hf3); send(8'hff); send(8'h0c); send(8'h26); send(8'hc1); send(8'h47); send(8'hc0); send(8'hf1); send(8'hff); send(8'hdd); send(8'h46); send(8'he1); send(8'h35); send(8'h40); send(8'h6b); send(8'h65); send(8'h65); send(8'h48); send(8'h48); send(8'hfa); send(8'h1f); send(8'hd6); send(8'hc6); send(8'h41); send(8'hf7); send(8'hff); send(8'hbb); send(8'hc5); send(8'ha7); send(8'h68); send(8'hb8); send(8'h10); send(8'he0); send(8'hcd); send(8'hc2); send(8'ha2); send(8'h41); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h69); send(8'hb8); send(8'hfc); send(8'h1f); send(8'hee); send(8'h42); send(8'h63); send(8'h07); send(8'h40); send(8'h4b); send(8'h65); send(8'h85); send(8'h69); send(8'h30); send(8'h04); send(8'hc0); send(8'hcd); send(8'h96); send(8'hb1); send(8'h26); send(8'hc0); send(8'h8b); send(8'hcd); send(8'hc7); send(8'h69); send(8'h18); send(8'h00); send(8'he0); send(8'hcd); send(8'h66); send(8'h62); send(8'hfa); send(8'hff); send(8'h9b); send(8'hc5); send(8'he7); send(8'h29); send(8'hc0); send(8'h03); send(8'he0); send(8'hb5); send(8'h96); send(8'h41); send(8'hb4); send(8'h3f); send(8'hbc); send(8'h85); send(8'h00); send(8'h2b); send(8'h50); send(8'h09); send(8'he0); send(8'hdd); send(8'ha6); send(8'h52); send(8'he7); send(8'hff); send(8'h2c); send(8'h0e); send(8'h21); send(8'h4b); send(8'hb0); send(8'hf6); send(8'h1f); send(8'hc6); send(8'h36); send(8'h42); send(8'heb); send(8'hbf); send(8'h9b); send(8'h6d); send(8'h45); send(8'h6b); send(8'h30); send(8'h0f); send(8'he0); send(8'hd5); send(8'hb2); send(8'h53); send(8'hf0); send(8'hff); send(8'h8b); send(8'h65); send(8'ha7); send(8'h2b); send(8'h30); send(8'hfd); send(8'hdf); send(8'hcd); send(8'hb6); send(8'hc3); send(8'h09); send(8'h40); send(8'h8b); send(8'h8c); send(8'h03); send(8'h2d); send(8'h10); send(8'h07); send(8'h00); send(8'hee); send(8'h92); send(8'hf1); send(8'h0e); send(8'h00); send(8'hdc); send(8'h25); send(8'h63); send(8'h2d); send(8'h18); send(8'h01); send(8'ha0); send(8'had); send(8'h56); send(8'hb3); send(8'he8); send(8'h3f); send(8'hcc); send(8'h2d); send(8'hc3); send(8'h4d); send(8'h98); send(8'h03); send(8'hc0); send(8'hbd); send(8'ha6); send(8'h15); send(8'hee); send(8'hbf); send(8'h8b); send(8'hc5); send(8'h4d); send(8'h2e); send(8'h98); send(8'hef); send(8'h9f); send(8'ha5); send(8'hd2); send(8'hc5); send(8'h2f); send(8'h40); send(8'h7b); send(8'hc5); send(8'h0d); send(8'h4f); send(8'hb0); send(8'h09); send(8'ha0); send(8'hb5); send(8'h56); send(8'h44); send(8'h04); send(8'h80); send(8'h8b); send(8'had); send(8'h48); send(8'h2f); send(8'he8); send(8'he4); send(8'hdf); send(8'hcd); send(8'h82); send(8'h04); send(8'h1a); send(8'h40); send(8'h2b); send(8'h65); send(8'he8); send(8'h6f); send(8'hb8); send(8'hd2); send(8'h1f); send(8'h00); send(8'h08); send(8'h50); send(8'h06); send(8'h80); send(8'h9b); send(8'he5); send(8'he9); send(8'h30); send(8'h90); send(8'h23); send(8'h80); send(8'had); send(8'he6); send(8'h73); send(8'h36); send(8'hc0); send(8'h9b); send(8'h85); send(8'h83); send(8'h71); send(8'h10); send(8'hff); send(8'hdf); send(8'ha5); send(8'h52); send(8'h44); send(8'h0c); send(8'hc0); send(8'h8b); send(8'had); send(8'he8); send(8'h31); send(8'hb0); send(8'hff); send(8'hdf); send(8'hcd); send(8'hc2); send(8'h18); send(8'h2a); send(8'h00); send(8'hda); send(8'h44); send(8'h44); send(8'h32); send(8'he0); send(8'he6); send(8'hbf); send(8'had); send(8'he2); send(8'h54); send(8'h3f); send(8'h80); send(8'h9b); send(8'h8d); send(8'h91); send(8'h32); send(8'h80); send(8'hf2); send(8'hdf); send(8'ha5); send(8'ha2); send(8'h97); send(8'h08); send(8'h80); send(8'h7b); send(8'h05); send(8'h2f); send(8'h33); send(8'hf8); send(8'hfe); send(8'hdf); send(8'hcd); send(8'h92); send(8'h95); send(8'hfa); send(8'hbf); send(8'h9b); send(8'had); send(8'h68); send(8'h33); send(8'h08); send(8'hf7); send(8'h1f); send(8'he6); send(8'hc6); send(8'h81); send(8'h1b); send(8'h80); send(8'h8b); send(8'h85); send(8'he9); send(8'h73); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h90); send(8'h3c); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h7b); send(8'hed); send(8'h00); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h8b); send(8'h8d); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hfb); send(8'ha4); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h0b); send(8'h05); send(8'h0b); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h1a); send(8'ha5); send(8'h0b); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'h05); send(8'h0d); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h0a); send(8'h6d); send(8'h0d); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h7b); send(8'h8d); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h1a); send(8'he5); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h2b); send(8'h85); send(8'h12); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'h25); send(8'h13); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'h65); send(8'h13); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h60); send(8'h2c); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'hba); send(8'h6c); send(8'h08); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hac); send(8'hed); send(8'h09); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h4b); send(8'h45); send(8'h0b); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h6b); send(8'hc5); send(8'h0d); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h5b); send(8'h45); send(8'h0e); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h8b); send(8'h4d); send(8'h0f); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h4b); send(8'hed); send(8'h0f); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hbc); send(8'he5); send(8'h10); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'hfc); send(8'h85); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h3a); send(8'hed); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h1c); send(8'h46); send(8'h12); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h9b); send(8'hed); send(8'h13); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h20); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'he0); send(8'h89); send(8'hd4); send(8'h20); send(8'h9d); end
      begin
        recv(b); if (b !== 8'heb) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 0: got %h expected eb", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h89) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 3: got %h expected 89", b); end
        recv(b); if (b !== 8'hd4) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 4: got %h expected d4", b); end
        recv(b); if (b !== 8'h20) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 5: got %h expected 20", b); end
        recv(b); if (b !== 8'h9d) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 6: got %h expected 9d", b); end
        recv(b); if (b !== 8'h1b) begin bad = bad + 1; if (bad < 8) $display("upload slot 1 byte 7: got %h expected 1b", b); end
      end
    join
    fork
      begin send(8'hea); send(8'h02); send(8'h2b); send(8'h00); send(8'hb8); send(8'h2e); send(8'h60); send(8'h1e); send(8'h23); send(8'h50); send(8'h01); send(8'h00); send(8'h4d); send(8'h0e); send(8'h00); send(8'h21); send(8'h60); send(8'hf8); send(8'h5f); send(8'hf6); send(8'h22); send(8'h20); send(8'hf5); send(8'hbf); send(8'h1c); send(8'h86); send(8'h60); send(8'h01); send(8'h60); send(8'hfd); send(8'h7f); send(8'h0e); send(8'h23); send(8'hb0); send(8'h7d); send(8'hff); send(8'h3c); send(8'h46); send(8'h80); send(8'h21); send(8'h70); send(8'h0e); send(8'h40); send(8'h0e); send(8'h27); send(8'h30); send(8'h5a); send(8'h00); send(8'h00); send(8'h10); send(8'he0); send(8'h01); send(8'hf0); send(8'h01); send(8'h40); send(8'h06); send(8'h37); send(8'h30); send(8'hf8); send(8'h7f); send(8'hfc); send(8'h4d); send(8'he0); send(8'h02); send(8'h58); send(8'h19); send(8'h40); send(8'hfe); send(8'h32); send(8'h80); send(8'h03); send(8'h80); send(8'hac); send(8'h45); send(8'h00); send(8'h23); send(8'h78); send(8'he4); send(8'h7f); send(8'h16); send(8'h37); send(8'h20); send(8'h0c); send(8'h00); send(8'h1b); send(8'h25); send(8'h80); send(8'h43); send(8'h58); send(8'h34); send(8'h60); send(8'h1e); send(8'h23); send(8'h60); send(8'hfe); send(8'hff); send(8'h2c); send(8'h26); send(8'ha0); send(8'h23); send(8'h60); send(8'h1b); send(8'h40); send(8'h0e); send(8'h23); send(8'h40); send(8'h3a); send(8'hc0); send(8'h3c); send(8'h66); send(8'hc0); send(8'h23); send(8'he0); send(8'h0d); send(8'h20); send(8'hf6); send(8'h42); send(8'h00); send(8'h04); send(8'h80); send(8'h0c); send(8'h8e); send(8'h00); send(8'h44); send(8'ha8); send(8'hff); send(8'h5f); send(8'hf6); send(8'h16); send(8'hb0); send(8'h01); send(8'h80); send(8'hcc); send(8'h05); send(8'h60); send(8'h04); send(8'h88); send(8'hfc); send(8'h3f); send(8'hee); send(8'h42); send(8'h30); send(8'hf8); send(8'hff); send(8'h2c); send(8'h4e); send(8'h80); send(8'h04); send(8'h38); send(8'hf7); send(8'h7f); send(8'h16); send(8'h33); send(8'he0); send(8'h05); send(8'h80); send(8'hdc); send(8'h2d); send(8'h00); send(8'h45); send(8'he0); send(8'hfc); send(8'h1f); send(8'hc6); send(8'h36); send(8'h02); send(8'h0a); send(8'h00); send(8'hac); send(8'h65); send(8'h44); send(8'h05); send(8'h58); send(8'h01); send(8'he0); send(8'hb5); send(8'hd6); send(8'h51); send(8'haf); send(8'hff); send(8'hbb); send(8'he5); send(8'hc1); send(8'h25); send(8'hc0); send(8'hfc); send(8'hff); send(8'hc5); send(8'h72); send(8'hb1); send(8'h4d); send(8'hbf); send(8'h9b); send(8'h85); send(8'he1); send(8'h26); send(8'h10); send(8'h22); send(8'he0); send(8'hc5); send(8'h42); send(8'h52); send(8'hef); send(8'hbf); send(8'h8b); send(8'h05); send(8'h24); send(8'h47); send(8'h30); send(8'hfb); send(8'hdf); send(8'h95); send(8'hb2); send(8'h80); send(8'h16); send(8'hc0); send(8'h8b); send(8'h0d); send(8'h44); send(8'h27); send(8'h78); send(8'hde); send(8'h7f); send(8'h85); send(8'hc6); send(8'hf0); send(8'he1); send(8'hbf); send(8'h7b); send(8'h8d); send(8'he1); send(8'h27); send(8'h98); send(8'hfb); send(8'hdf); send(8'hb5); send(8'ha6); send(8'h62); send(8'h36); send(8'h40); send(8'hfb); send(8'he4); send(8'h47); send(8'h29); send(8'hc0); send(8'h0c); send(8'h40); send(8'he6); send(8'h52); send(8'h40); send(8'hd8); send(8'hff); send(8'h9b); send(8'h65); send(8'h21); send(8'h6a); send(8'h20); send(8'h05); send(8'h00); send(8'hde); send(8'h72); send(8'he1); send(8'h46); send(8'h80); send(8'h6b); send(8'h45); send(8'h87); send(8'h2a); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h20); send(8'hff); send(8'h3f); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hdc); send(8'h05); send(8'h00); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'hda); send(8'h2c); send(8'h00); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'hfa); send(8'h04); send(8'h01); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'hb9); send(8'hac); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h4b); send(8'h05); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h3b); send(8'h45); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h0a); send(8'hcd); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h1b); send(8'h4d); send(8'h09); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'ha0); send(8'h0f); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h1b); send(8'h05); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'hea); send(8'h84); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'hc5); send(8'h03); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hbb); send(8'h8c); send(8'h04); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h1a); send(8'hed); send(8'h06); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h2b); send(8'h2d); send(8'h07); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h2b); send(8'h25); send(8'h0a); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h1a); send(8'h8d); send(8'h0a); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h20); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'he0); send(8'h6e); send(8'hfe); send(8'hae); send(8'h82); end
      begin
        recv(b); if (b !== 8'heb) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 0: got %h expected eb", b); end
        recv(b); if (b !== 8'h02) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 1: got %h expected 02", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 2: got %h expected 01", b); end
        recv(b); if (b !== 8'h68) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 3: got %h expected 68", b); end
        recv(b); if (b !== 8'h41) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 4: got %h expected 41", b); end
        recv(b); if (b !== 8'h88) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 5: got %h expected 88", b); end
        recv(b); if (b !== 8'hee) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 6: got %h expected ee", b); end
        recv(b); if (b !== 8'h22) begin bad = bad + 1; if (bad < 8) $display("upload slot 2 byte 7: got %h expected 22", b); end
      end
    join
    fork
      begin send(8'he1); send(8'h02); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h02); end
      begin
        recv(b); if (b !== 8'he3) begin bad = bad + 1; if (bad < 8) $display("run on empty slot byte 0: got %h expected e3", b); end
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he6) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e6", b); end
        recv(b); if (b !== 8'h05) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 05", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h01); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h22) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 22", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 3d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hfa); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'hf1); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h0a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 0a", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h81); send(8'h81); send(8'h81); send(8'h81); send(8'h81); send(8'h81); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h06); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'hb3) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected b3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h0a); send(8'h0a); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h07); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 09", b); end
        recv(b); if (b !== 8'ha8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected a8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7f); send(8'h81); send(8'h7f); send(8'h81); send(8'h7f); send(8'h81); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h41); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h1d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 1d", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 17", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h58); send(8'h1f); send(8'h64); send(8'h66); send(8'h27); send(8'h06); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hbe) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected be", b); end
        recv(b); if (b !== 8'h37) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 37", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h41); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'h04) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 04", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0b); send(8'hfc); send(8'h59); send(8'h5e); send(8'hfd); send(8'hee); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'ha9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hf8) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected f8", b); end
        recv(b); if (b !== 8'h14) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 14", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h17); send(8'h3e); send(8'h39); send(8'h39); send(8'h3d); send(8'h09); send(8'h09); send(8'h3a); send(8'h7f); send(8'h63); send(8'h7f); send(8'h1b); send(8'h0d); send(8'h10); send(8'h1f); send(8'h1a); send(8'h23); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected e2", b); end
        recv(b); if (b !== 8'h53) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 53", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'hff); send(8'h28); send(8'h28); send(8'hff); send(8'h29); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h75); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 07", b); end
        recv(b); if (b !== 8'h1e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 1e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0e); send(8'h0f); send(8'h15); send(8'h2b); send(8'h3e); send(8'h19); send(8'h11); send(8'h14); send(8'h1f); send(8'h0f); send(8'h13); send(8'h28); send(8'h43); send(8'h1a); send(8'h11); send(8'h0e); send(8'hbf); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0b", b); end
        recv(b); if (b !== 8'h26) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 26", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hf8); send(8'hff); send(8'h31); send(8'h57); send(8'h7f); send(8'h38); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h36); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h10) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 10", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2f); send(8'h28); send(8'h29); send(8'h2d); send(8'h3b); send(8'h6c); send(8'h7f); send(8'h25); send(8'h2b); send(8'h10); send(8'h11); send(8'h4b); send(8'h32); send(8'h2a); send(8'h28); send(8'h2d); send(8'h41); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h25) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 25", b); end
        recv(b); if (b !== 8'h66) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 66", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd5); send(8'h37); send(8'h2f); send(8'h43); send(8'h03); send(8'hfa); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h7b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hb8) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected b8", b); end
        recv(b); if (b !== 8'h4d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 4d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h29); send(8'h10); send(8'h0d); send(8'h0c); send(8'h0c); send(8'h0d); send(8'h12); send(8'h22); send(8'h4c); send(8'h1a); send(8'h16); send(8'h24); send(8'h1d); send(8'h20); send(8'h23); send(8'h29); send(8'hc9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h1b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 1b", b); end
        recv(b); if (b !== 8'hd3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hf9); send(8'hfd); send(8'h38); send(8'h3a); send(8'h11); send(8'hf2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 13", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 13", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7b); send(8'h23); send(8'h18); send(8'h15); send(8'h15); send(8'h15); send(8'h7f); send(8'h1f); send(8'h1e); send(8'h29); send(8'h1c); send(8'h18); send(8'h18); send(8'h18); send(8'h1d); send(8'h35); send(8'h91); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3d", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ff", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfd); send(8'hfe); send(8'h1b); send(8'h1a); send(8'h10); send(8'hf0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h30); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 13", b); end
        recv(b); if (b !== 8'h02) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 02", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h12); send(8'h0e); send(8'h0f); send(8'h1f); send(8'h17); send(8'h23); send(8'h3a); send(8'h1b); send(8'h11); send(8'h0e); send(8'h0f); send(8'h13); send(8'h1b); send(8'h3a); send(8'h46); send(8'h1b); send(8'hd5); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h16) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 16", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 3d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'he5); send(8'h09); send(8'h50); send(8'h49); send(8'h0f); send(8'h1e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hb4); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h15) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 15", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h08); send(8'h06); send(8'h08); send(8'h0e); send(8'h1a); send(8'h1c); send(8'h1c); send(8'h66); send(8'h38); send(8'h37); send(8'h57); send(8'h53); send(8'h46); send(8'h3b); send(8'h13); send(8'h0b); send(8'h95); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h61) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 61", b); end
        recv(b); if (b !== 8'hae) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ae", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h04); send(8'h02); send(8'h62); send(8'h5d); send(8'h0a); send(8'h33); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h02); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hf7) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected f7", b); end
        recv(b); if (b !== 8'h24) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 24", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1a); send(8'h30); send(8'h79); send(8'h22); send(8'h17); send(8'h20); send(8'h5b); send(8'h20); send(8'h12); send(8'h0e); send(8'h0e); send(8'h11); send(8'h17); send(8'h13); send(8'h11); send(8'h14); send(8'h26); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h11) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 11", b); end
        recv(b); if (b !== 8'h3b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 3b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h03); send(8'h00); send(8'h62); send(8'h5f); send(8'h13); send(8'h1c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hf3); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'h24) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 24", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1b); send(8'h11); send(8'h10); send(8'h10); send(8'h11); send(8'h17); send(8'h2a); send(8'h0d); send(8'h0f); send(8'h26); send(8'h24); send(8'h17); send(8'h16); send(8'h1e); send(8'h7f); send(8'h4c); send(8'h1b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0d", b); end
        recv(b); if (b !== 8'hf4) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f4", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h04); send(8'hfc); send(8'h15); send(8'h1e); send(8'heb); send(8'h23); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h41); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 07", b); end
        recv(b); if (b !== 8'h27) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 27", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1c); send(8'h14); send(8'h14); send(8'h14); send(8'h18); send(8'h23); send(8'h4f); send(8'h1d); send(8'h0f); send(8'h12); send(8'h3d); send(8'h68); send(8'h3a); send(8'h2a); send(8'h27); send(8'h27); send(8'h78); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 01", b); end
        recv(b); if (b !== 8'hb9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h05); send(8'hff); send(8'h3e); send(8'h3b); send(8'h09); send(8'hf8); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h7e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfa) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fa", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h17); send(8'h0f); send(8'h0b); send(8'h0a); send(8'h0a); send(8'h0a); send(8'h0d); send(8'h2f); send(8'h2f); send(8'h28); send(8'h1d); send(8'h1a); send(8'h1a); send(8'h1c); send(8'h23); send(8'h44); send(8'hb7); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h19) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 19", b); end
        recv(b); if (b !== 8'hd1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h09); send(8'hfe); send(8'h1b); send(8'h1f); send(8'hc5); send(8'h19); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h1f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hed) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ed", b); end
        recv(b); if (b !== 8'hfb) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fb", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1d); send(8'h2d); send(8'h24); send(8'h1f); send(8'h70); send(8'h3d); send(8'h51); send(8'h0d); send(8'h0d); send(8'h0c); send(8'h4f); send(8'h46); send(8'h25); send(8'h1a); send(8'h18); send(8'h19); send(8'hb7); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'he0) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected e0", b); end
        recv(b); if (b !== 8'he9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h01); send(8'h2a); send(8'h2a); send(8'h14); send(8'h05); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h16) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 16", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h3d); send(8'h3e); send(8'h35); send(8'h3b); send(8'h55); send(8'h4b); send(8'h4b); send(8'h1a); send(8'h10); send(8'h0f); send(8'h0b); send(8'h0d); send(8'h14); send(8'h24); send(8'h24); send(8'h29); send(8'had); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'h29) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 29", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h02); send(8'h02); send(8'h06); send(8'h6c); send(8'h15); send(8'h16); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'ha1); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he4) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e4", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1f); send(8'h77); send(8'h29); send(8'h19); send(8'h18); send(8'h65); send(8'h23); send(8'h15); send(8'h0f); send(8'h0d); send(8'h0f); send(8'h14); send(8'h0f); send(8'h0d); send(8'h0d); send(8'h11); send(8'h07); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ff", b); end
        recv(b); if (b !== 8'h16) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 16", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h07); send(8'h02); send(8'h22); send(8'h1f); send(8'h08); send(8'h19); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he7) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e7", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h27); send(8'h2e); send(8'h2b); send(8'h2b); send(8'h4f); send(8'h37); send(8'h31); send(8'h31); send(8'h36); send(8'h32); send(8'h2e); send(8'h2e); send(8'h32); send(8'h43); send(8'h59); send(8'h24); send(8'h4a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h53) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 53", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 28", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h02); send(8'h15); send(8'h19); send(8'h01); send(8'h04); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h33); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 13", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4b); send(8'h7f); send(8'h6f); send(8'h2c); send(8'h34); send(8'h32); send(8'h41); send(8'h50); send(8'h4f); send(8'h56); send(8'h29); send(8'h26); send(8'h0d); send(8'h07); send(8'h08); send(8'h17); send(8'h84); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h6d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 6d", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 08", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hea); send(8'h06); send(8'h51); send(8'h4d); send(8'h33); send(8'h2b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hec); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 13", b); end
        recv(b); if (b !== 8'h39) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 39", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h46); send(8'h1c); send(8'h0c); send(8'h08); send(8'h06); send(8'h05); send(8'h04); send(8'h08); send(8'h06); send(8'h05); send(8'h07); send(8'h0d); send(8'h1d); send(8'h39); send(8'h37); send(8'h40); send(8'h7a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hc1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected c1", b); end
        recv(b); if (b !== 8'h1d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 1d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h01); send(8'h1f); send(8'h1e); send(8'h14); send(8'hdf); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h2f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 01", b); end
        recv(b); if (b !== 8'hfa) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fa", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h04); send(8'h54); send(8'h3d); send(8'h36); send(8'h36); send(8'h09); send(8'h04); send(8'h03); send(8'h03); send(8'h03); send(8'h06); send(8'h59); send(8'h31); send(8'h33); send(8'h05); send(8'h04); send(8'he4); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 07", b); end
        recv(b); if (b !== 8'hcc) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected cc", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h01); send(8'hf6); send(8'h23); send(8'h32); send(8'h26); send(8'hfb); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h23) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 23", b); end
        recv(b); if (b !== 8'h4a) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 4a", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h3c); send(8'h29); send(8'h21); send(8'h1f); send(8'h20); send(8'h25); send(8'h34); send(8'h20); send(8'h11); send(8'h07); send(8'h06); send(8'h05); send(8'h06); send(8'h16); send(8'h1a); send(8'h39); send(8'hd1); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 01", b); end
        recv(b); if (b !== 8'h4a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 4a", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfc); send(8'hfd); send(8'h3a); send(8'h3f); send(8'h02); send(8'hd5); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h49); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 0e", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 03", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h38); send(8'h20); send(8'h1b); send(8'h1a); send(8'h1b); send(8'h20); send(8'h2f); send(8'h09); send(8'h0a); send(8'h26); send(8'h20); send(8'h1f); send(8'h38); send(8'h4a); send(8'h3c); send(8'h3a); send(8'h68); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'he8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected e8", b); end
        recv(b); if (b !== 8'hc1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hbb); send(8'h08); send(8'h74); send(8'h6e); send(8'h32); send(8'hf3); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hca); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h1c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 1c", b); end
        recv(b); if (b !== 8'h19) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 19", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h67); send(8'h2d); send(8'h21); send(8'h1d); send(8'h1d); send(8'h14); send(8'h0d); send(8'h0b); send(8'h0b); send(8'h0c); send(8'h11); send(8'h25); send(8'h7f); send(8'h71); send(8'h1d); send(8'h22); send(8'h98); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hd0) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected d0", b); end
        recv(b); if (b !== 8'he1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h00); send(8'h7c); send(8'h6b); send(8'h54); send(8'hf4); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h2d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h02) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 02", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 07", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h06); send(8'h04); send(8'h06); send(8'h0a); send(8'h13); send(8'h11); send(8'h10); send(8'h16); send(8'h26); send(8'h48); send(8'h23); send(8'h25); send(8'h4c); send(8'h44); send(8'h11); send(8'h09); send(8'hc5); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h15) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 15", b); end
        recv(b); if (b !== 8'hde) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected de", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h2f); send(8'hc1); send(8'h19); send(8'h20); send(8'h0b); send(8'h0c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h40); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h49) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 49", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 28", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h19); send(8'h19); send(8'h1e); send(8'h31); send(8'h56); send(8'h58); send(8'h65); send(8'h38); send(8'h36); send(8'h2d); send(8'h1b); send(8'h15); send(8'h14); send(8'h14); send(8'h16); send(8'h1b); send(8'hb9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5a", b); end
        recv(b); if (b !== 8'h50) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 50", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h1c); send(8'hdf); send(8'h60); send(8'h52); send(8'h1c); send(8'hfb); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hc4); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 17", b); end
        recv(b); if (b !== 8'hec) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected ec", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h27); send(8'h28); send(8'h34); send(8'h5d); send(8'h78); send(8'h5d); send(8'h55); send(8'h23); send(8'h37); send(8'h13); send(8'h0d); send(8'h0b); send(8'h0b); send(8'h0c); send(8'h0e); send(8'h1d); send(8'hd2); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h37) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 37", b); end
        recv(b); if (b !== 8'h55) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 55", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h02); send(8'hff); send(8'h19); send(8'h1b); send(8'hf4); send(8'h06); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h2f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfe) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fe", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 06", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h3e); send(8'h1a); send(8'h1a); send(8'h1a); send(8'h1a); send(8'h4b); send(8'h47); send(8'h10); send(8'h0e); send(8'h15); send(8'h4e); send(8'h4f); send(8'h2f); send(8'h13); send(8'h13); send(8'h37); send(8'h95); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hfd) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected fd", b); end
        recv(b); if (b !== 8'hc9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h02); send(8'h01); send(8'h30); send(8'h33); send(8'h08); send(8'h11); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h7f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfa) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fa", b); end
        recv(b); if (b !== 8'h22) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 22", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h05); send(8'h29); send(8'h24); send(8'h35); send(8'h66); send(8'h19); send(8'h0c); send(8'h08); send(8'h07); send(8'h06); send(8'h08); send(8'h11); send(8'h2d); send(8'h3a); send(8'h03); send(8'h03); send(8'hae); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ff", b); end
        recv(b); if (b !== 8'he1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h00); send(8'hff); send(8'h46); send(8'h45); send(8'h0b); send(8'h09); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h9e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h02) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 02", b); end
        recv(b); if (b !== 8'h14) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 14", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1f); send(8'h25); send(8'h1d); send(8'h1c); send(8'h49); send(8'h56); send(8'h1f); send(8'h12); send(8'h12); send(8'h16); send(8'h22); send(8'h22); send(8'h47); send(8'h29); send(8'h20); send(8'h1f); send(8'h69); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h21) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 21", b); end
        recv(b); if (b !== 8'h59) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 59", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hf6); send(8'h03); send(8'h34); send(8'h31); send(8'hf8); send(8'h1a); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h70); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 08", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 08", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h3e); send(8'h23); send(8'h1d); send(8'h1c); send(8'h1c); send(8'h21); send(8'h2f); send(8'h7a); send(8'h12); send(8'h11); send(8'h1c); send(8'h31); send(8'h52); send(8'h21); send(8'h50); send(8'h50); send(8'h04); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h10) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 10", b); end
        recv(b); if (b !== 8'h11) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 11", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'hff); send(8'h2c); send(8'h29); send(8'h04); send(8'he8); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h3e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 06", b); end
        recv(b); if (b !== 8'hf0) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected f0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h33); send(8'h33); send(8'h44); send(8'h18); send(8'h17); send(8'h58); send(8'h32); send(8'h18); send(8'h10); send(8'h0d); send(8'h0e); send(8'h12); send(8'h1b); send(8'h3f); send(8'h7f); send(8'h7f); send(8'h11); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 07", b); end
        recv(b); if (b !== 8'h2e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 2e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfd); send(8'h00); send(8'h27); send(8'h21); send(8'h0c); send(8'h09); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h5a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 06", b); end
        recv(b); if (b !== 8'hfd) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fd", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h26); send(8'h16); send(8'h1d); send(8'h6e); send(8'h04); send(8'h04); send(8'h06); send(8'h0e); send(8'h0a); send(8'h0b); send(8'h7f); send(8'h2d); send(8'h2d); send(8'h31); send(8'h68); send(8'h5f); send(8'hca); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hba) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ba", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfb); send(8'h01); send(8'h18); send(8'h19); send(8'h13); send(8'he1); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h21); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h0c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 0c", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 01", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4b); send(8'h1c); send(8'h1a); send(8'h19); send(8'h65); send(8'h69); send(8'h35); send(8'h2f); send(8'h4b); send(8'h4d); send(8'h7f); send(8'h73); send(8'h53); send(8'h3b); send(8'h14); send(8'h4c); send(8'h45); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h56) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 56", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 0e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfd); send(8'h00); send(8'h1c); send(8'h24); send(8'he2); send(8'h0e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h2d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 09", b); end
        recv(b); if (b !== 8'h14) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 14", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h50); send(8'h0f); send(8'h12); send(8'h2c); send(8'h63); send(8'h16); send(8'h09); send(8'h06); send(8'h05); send(8'h04); send(8'h06); send(8'h0e); send(8'h21); send(8'h21); send(8'h24); send(8'h36); send(8'hdf); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hc9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected c9", b); end
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd6); send(8'h08); send(8'h53); send(8'h4c); send(8'h16); send(8'hd0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h63); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h26) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 26", b); end
        recv(b); if (b !== 8'he6) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected e6", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h52); send(8'h2a); send(8'h14); send(8'h08); send(8'h04); send(8'h02); send(8'h00); send(8'h03); send(8'h07); send(8'h3c); send(8'h12); send(8'h08); send(8'h07); send(8'h12); send(8'h0c); send(8'h0f); send(8'h33); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hce) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ce", b); end
        recv(b); if (b !== 8'h1c) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 1c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h05); send(8'hfe); send(8'h1f); send(8'h19); send(8'h1b); send(8'hf6); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h4c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfb) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fb", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fc", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h53); send(8'h24); send(8'h25); send(8'h42); send(8'h31); send(8'h7f); send(8'h20); send(8'h0d); send(8'h07); send(8'h04); send(8'h05); send(8'h08); send(8'h0d); send(8'h1e); send(8'h38); send(8'h3e); send(8'h75); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hca) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ca", b); end
        recv(b); if (b !== 8'hb5) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b5", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h00); send(8'h03); send(8'h19); send(8'h20); send(8'he4); send(8'h01); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h21); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hf1) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected f1", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 09", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h11); send(8'h0e); send(8'h0f); send(8'h14); send(8'h1d); send(8'h24); send(8'h23); send(8'h28); send(8'h1e); send(8'h1b); send(8'h73); send(8'h5d); send(8'h44); send(8'h3d); send(8'h3d); send(8'h45); send(8'hdb); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3a", b); end
        recv(b); if (b !== 8'hb8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h03); send(8'h47); send(8'h45); send(8'h01); send(8'hfe); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h8c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'h04) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 04", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0c); send(8'h08); send(8'h08); send(8'h0a); send(8'h0e); send(8'h19); send(8'h5b); send(8'h3d); send(8'h09); send(8'h0b); send(8'h5b); send(8'h1a); send(8'h0e); send(8'h09); send(8'h07); send(8'h09); send(8'h96); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'he9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected e9", b); end
        recv(b); if (b !== 8'h8d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 8d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hab); send(8'h0f); send(8'h6a); send(8'h68); send(8'hfe); send(8'h14); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h9e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h1c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 1c", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 17", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h72); send(8'h71); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h36); send(8'h22); send(8'h2c); send(8'h50); send(8'h1c); send(8'h1b); send(8'h33); send(8'h2c); send(8'h2c); send(8'h2e); send(8'h3e); send(8'h63); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3e", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 28", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h00); send(8'h1d); send(8'h1a); send(8'h0f); send(8'hf9); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h3d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 06", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h17); send(8'h13); send(8'h14); send(8'h17); send(8'h20); send(8'h3e); send(8'h52); send(8'h33); send(8'h25); send(8'h32); send(8'h7f); send(8'h2f); send(8'h31); send(8'h7f); send(8'h54); send(8'h24); send(8'h66); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h4b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 4b", b); end
        recv(b); if (b !== 8'hf8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h05); send(8'hd6); send(8'h5d); send(8'h5b); send(8'h06); send(8'hf2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h8b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h47) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 47", b); end
        recv(b); if (b !== 8'h05) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 05", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1c); send(8'h1b); send(8'h34); send(8'h1d); send(8'h15); send(8'h12); send(8'h11); send(8'h15); send(8'h22); send(8'h5a); send(8'h1a); send(8'h1f); send(8'h7f); send(8'h58); send(8'h45); send(8'h46); send(8'hed); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 17", b); end
        recv(b); if (b !== 8'hf7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd0); send(8'h08); send(8'h5c); send(8'h5d); send(8'h0a); send(8'h0e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'ha9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h24) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 24", b); end
        recv(b); if (b !== 8'h23) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 23", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h52); send(8'h7f); send(8'h7e); send(8'h59); send(8'h1f); send(8'h1e); send(8'h1f); send(8'h42); send(8'h38); send(8'h38); send(8'h3c); send(8'h11); send(8'h0e); send(8'h7f); send(8'h7f); send(8'h72); send(8'h82); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h52) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 52", b); end
        recv(b); if (b !== 8'hcb) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected cb", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0b); send(8'h01); send(8'h44); send(8'h43); send(8'h0a); send(8'hf6); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h93); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hed) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ed", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 08", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1a); send(8'h1b); send(8'h24); send(8'h20); send(8'h20); send(8'h22); send(8'h1a); send(8'h17); send(8'h17); send(8'h18); send(8'h20); send(8'h3d); send(8'h43); send(8'h0c); send(8'h06); send(8'h05); send(8'hd3); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2b", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ff", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0d); send(8'hfb); send(8'h56); send(8'h56); send(8'h00); send(8'h2c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'he0); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hf7) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected f7", b); end
        recv(b); if (b !== 8'h29) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 29", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h24); send(8'h23); send(8'h58); send(8'h1a); send(8'h12); send(8'h0f); send(8'h0e); send(8'h44); send(8'h3f); send(8'h39); send(8'h14); send(8'h12); send(8'h1b); send(8'h7c); send(8'h3d); send(8'h3c); send(8'hdb); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 28", b); end
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hff); send(8'h00); send(8'h1c); send(8'h1b); send(8'hfe); send(8'h0b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h3f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 06", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h16); send(8'h19); send(8'h18); send(8'h18); send(8'h1a); send(8'h1e); send(8'h41); send(8'h57); send(8'h55); send(8'h54); send(8'h4c); send(8'h4b); send(8'h26); send(8'h18); send(8'h14); send(8'h14); send(8'hd6); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h72) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 72", b); end
        recv(b); if (b !== 8'had) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ad", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h04); send(8'h01); send(8'h18); send(8'h19); send(8'h11); send(8'hec); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h33); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hed) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ed", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 06", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1a); send(8'h43); send(8'h32); send(8'h07); send(8'h05); send(8'h05); send(8'h3e); send(8'h4a); send(8'h4a); send(8'h22); send(8'h27); send(8'h56); send(8'h4d); send(8'h39); send(8'h1d); send(8'h1a); send(8'hcf); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h55) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 55", b); end
        recv(b); if (b !== 8'h9f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 9f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h01); send(8'h03); send(8'h6d); send(8'h5d); send(8'h44); send(8'h0a); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h1c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hf9) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected f9", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 09", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h16); send(8'h05); send(8'h03); send(8'h03); send(8'h08); send(8'h05); send(8'h01); send(8'h05); send(8'h54); send(8'h1c); send(8'h16); send(8'h13); send(8'h13); send(8'h14); send(8'h24); send(8'h31); send(8'h4a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hbe) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected be", b); end
        recv(b); if (b !== 8'h30) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 30", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h00); send(8'hff); send(8'h34); send(8'h2f); send(8'h0d); send(8'hfc); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h02) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 02", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fc", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2e); send(8'h23); send(8'h23); send(8'h23); send(8'h1c); send(8'h14); send(8'h11); send(8'h13); send(8'h17); send(8'h23); send(8'h54); send(8'h37); send(8'h20); send(8'h26); send(8'h56); send(8'h59); send(8'ha6); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 17", b); end
        recv(b); if (b !== 8'hb7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h00); send(8'h01); send(8'h3e); send(8'h3d); send(8'hfd); send(8'hf9); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h72); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfd) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fd", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h50); send(8'h58); send(8'h59); send(8'h7f); send(8'h6c); send(8'h39); send(8'h38); send(8'h62); send(8'h4a); send(8'h44); send(8'h45); send(8'h49); send(8'h37); send(8'h31); send(8'h31); send(8'h39); send(8'hae); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h72) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 72", b); end
        recv(b); if (b !== 8'h16) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 16", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h01); send(8'h00); send(8'h27); send(8'h23); send(8'h0b); send(8'hfc); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h52); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfe) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fe", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fc", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h42); send(8'h75); send(8'h76); send(8'h71); send(8'h29); send(8'h1a); send(8'h16); send(8'h16); send(8'h17); send(8'h11); send(8'h10); send(8'h10); send(8'h11); send(8'h17); send(8'h28); send(8'h6a); send(8'h10); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h1b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 1b", b); end
        recv(b); if (b !== 8'h37) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 37", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfd); send(8'h01); send(8'h27); send(8'h29); send(8'h06); send(8'hfc); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h50); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h78); send(8'h2e); send(8'h20); send(8'h25); send(8'h62); send(8'h23); send(8'h15); send(8'h12); send(8'h12); send(8'h12); send(8'h18); send(8'h2d); send(8'h68); send(8'h47); send(8'h30); send(8'h2d); send(8'h0d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h10) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 10", b); end
        recv(b); if (b !== 8'h39) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 39", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hff); send(8'hff); send(8'h26); send(8'h26); send(8'h0f); send(8'hfa); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h53); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h05) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 05", b); end
        recv(b); if (b !== 8'h0b) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5a); send(8'h4d); send(8'h1e); send(8'h14); send(8'h10); send(8'h0e); send(8'h0e); send(8'h14); send(8'h27); send(8'h1b); send(8'h15); send(8'h15); send(8'h59); send(8'h47); send(8'h16); send(8'h16); send(8'h52); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0e", b); end
        recv(b); if (b !== 8'hf5) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f5", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h14); send(8'hf8); send(8'h20); send(8'h1c); send(8'hc0); send(8'h03); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h0b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hec) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ec", b); end
        recv(b); if (b !== 8'hd3) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected d3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h21); send(8'h55); send(8'h55); send(8'h40); send(8'h1f); send(8'h15); send(8'h13); send(8'h14); send(8'h17); send(8'h13); send(8'h13); send(8'h13); send(8'h17); send(8'h22); send(8'h4a); send(8'h37); send(8'h71); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h18) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 18", b); end
        recv(b); if (b !== 8'h20) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 20", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h02); send(8'h1c); send(8'h1c); send(8'h0e); send(8'hf9); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h3f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfd) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fd", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 09", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h17); send(8'h1c); send(8'h2e); send(8'h08); send(8'h08); send(8'h0a); send(8'h2f); send(8'h15); send(8'h16); send(8'h30); send(8'h39); send(8'h67); send(8'h34); send(8'h1d); send(8'h17); send(8'h17); send(8'h25); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h38) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 38", b); end
        recv(b); if (b !== 8'h86) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 86", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hda); send(8'h04); send(8'h41); send(8'h40); send(8'h0a); send(8'h01); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h2d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 2d", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0b); send(8'h0c); send(8'h11); send(8'h69); send(8'h56); send(8'h24); send(8'h19); send(8'h16); send(8'h16); send(8'h17); send(8'h1d); send(8'h1a); send(8'h1a); send(8'h1c); send(8'h23); send(8'h0b); send(8'h03); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h29) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 29", b); end
        recv(b); if (b !== 8'h38) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 38", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h3d); send(8'he9); send(8'h2d); send(8'h35); send(8'hdf); send(8'hf2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h59); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hec) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ec", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 07", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h07); send(8'h0e); send(8'h3d); send(8'h2f); send(8'h1e); send(8'h19); send(8'h18); send(8'h7f); send(8'h7f); send(8'h4d); send(8'h7c); send(8'h7d); send(8'h5a); send(8'h50); send(8'h19); send(8'h0a); send(8'he2); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h56) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 56", b); end
        recv(b); if (b !== 8'ha9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected a9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h07); send(8'hfe); send(8'h65); send(8'h5d); send(8'h0b); send(8'hfd); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hcf); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfa) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fa", b); end
        recv(b); if (b !== 8'hfb) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected fb", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h02); send(8'h1c); send(8'h1e); send(8'h25); send(8'h23); send(8'h12); send(8'h08); send(8'h06); send(8'h05); send(8'h04); send(8'h07); send(8'h0f); send(8'h2e); send(8'h0c); send(8'h04); send(8'h03); send(8'h05); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 08", b); end
        recv(b); if (b !== 8'he6) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e6", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h05); send(8'hf8); send(8'h30); send(8'h33); send(8'h02); send(8'he2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h44); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 0e", b); end
        recv(b); if (b !== 8'h02) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 02", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h44); send(8'h40); send(8'h40); send(8'h30); send(8'h1f); send(8'h16); send(8'h70); send(8'h2e); send(8'h33); send(8'h40); send(8'h1d); send(8'h1d); send(8'h52); send(8'h74); send(8'h71); send(8'h76); send(8'h22); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5a", b); end
        recv(b); if (b !== 8'hf1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h62); send(8'h10); send(8'h55); send(8'h52); send(8'h01); send(8'h04); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h1e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hbc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected bc", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 07", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h27); send(8'h13); send(8'h18); send(8'h08); send(8'h0b); send(8'h21); send(8'h13); send(8'h10); send(8'h0f); send(8'h66); send(8'h2a); send(8'h26); send(8'h21); send(8'h22); send(8'h28); send(8'h3e); send(8'h18); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ff", b); end
        recv(b); if (b !== 8'he7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'hfe); send(8'h35); send(8'h3a); send(8'hfd); send(8'hf5); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h5d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 08", b); end
        recv(b); if (b !== 8'h12) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 12", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h22); send(8'h11); send(8'h10); send(8'h10); send(8'h12); send(8'h42); send(8'h3c); send(8'h21); send(8'h23); send(8'h61); send(8'h11); send(8'h11); send(8'h5c); send(8'h6c); send(8'h23); send(8'h23); send(8'hb9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h48) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 48", b); end
        recv(b); if (b !== 8'h3c) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 3c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hbc); send(8'hf4); send(8'h53); send(8'h50); send(8'hf4); send(8'h23); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h3f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 3f", b); end
        recv(b); if (b !== 8'h11) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 11", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4c); send(8'h11); send(8'h15); send(8'h7f); send(8'h25); send(8'h12); send(8'h0d); send(8'h0c); send(8'h0d); send(8'h0f); send(8'h18); send(8'h1f); send(8'h1f); send(8'h24); send(8'h33); send(8'h70); send(8'h7b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hda) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected da", b); end
        recv(b); if (b !== 8'hf2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h04); send(8'hff); send(8'h4a); send(8'h44); send(8'hfd); send(8'hfb); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h89); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'hf2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected f2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4b); send(8'h27); send(8'h1b); send(8'h17); send(8'h17); send(8'h17); send(8'h1c); send(8'h33); send(8'h4a); send(8'h1a); send(8'h17); send(8'h2a); send(8'h53); send(8'h7f); send(8'h59); send(8'h4d); send(8'h3f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h33) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 33", b); end
        recv(b); if (b !== 8'he8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hff); send(8'hff); send(8'h18); send(8'h56); send(8'h7f); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hf3); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 09", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2e); send(8'h59); send(8'h0e); send(8'h0f); send(8'h11); send(8'h19); send(8'h48); send(8'h48); send(8'h50); send(8'h42); send(8'h12); send(8'h13); send(8'h15); send(8'h23); send(8'h1f); send(8'h30); send(8'h9d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h67) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 67", b); end
        recv(b); if (b !== 8'hf0) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h43); send(8'hf5); send(8'h6a); send(8'h68); send(8'h21); send(8'h01); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h2c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he5) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e5", b); end
        recv(b); if (b !== 8'h23) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 23", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7f); send(8'h71); send(8'h68); send(8'h26); send(8'h0e); send(8'h07); send(8'h05); send(8'h06); send(8'h07); send(8'h0b); send(8'h1b); send(8'h7f); send(8'h25); send(8'h1e); send(8'h68); send(8'h3e); send(8'h34); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hc8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected c8", b); end
        recv(b); if (b !== 8'h5d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 5d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h03); send(8'h00); send(8'h5a); send(8'h5a); send(8'h7f); send(8'h1e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h54); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'h6c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 6c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h25); send(8'h28); send(8'h1d); send(8'h19); send(8'h19); send(8'h12); send(8'h0b); send(8'h09); send(8'h09); send(8'h0a); send(8'h0e); send(8'h20); send(8'h7f); send(8'h76); send(8'h2b); send(8'h25); send(8'h49); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hcd) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected cd", b); end
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h02); send(8'hfe); send(8'h20); send(8'h24); send(8'h0a); send(8'hd6); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h24); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4c); send(8'h30); send(8'h2a); send(8'h29); send(8'h2a); send(8'h34); send(8'h11); send(8'h11); send(8'h12); send(8'h50); send(8'h21); send(8'h21); send(8'h22); send(8'h29); send(8'h64); send(8'h62); send(8'h05); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0d", b); end
        recv(b); if (b !== 8'h3b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 3b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h11); send(8'h02); send(8'h50); send(8'h48); send(8'h13); send(8'h1c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hda); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he3) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e3", b); end
        recv(b); if (b !== 8'h0d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h13); send(8'h0d); send(8'h0d); send(8'h0d); send(8'h0e); send(8'h14); send(8'h24); send(8'h25); send(8'h16); send(8'h17); send(8'h6c); send(8'h54); send(8'h21); send(8'h14); send(8'h11); send(8'h11); send(8'hea); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h33) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 33", b); end
        recv(b); if (b !== 8'ha8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected a8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hff); send(8'h01); send(8'h1c); send(8'h1d); send(8'h15); send(8'h03); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h51); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfe) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fe", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 17", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h23); send(8'h26); send(8'h1c); send(8'h19); send(8'h19); send(8'h1c); send(8'h40); send(8'h4e); send(8'h14); send(8'h0e); send(8'h14); send(8'h30); send(8'h30); send(8'h35); send(8'h26); send(8'h23); send(8'h56); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h15) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 15", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 13", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfe); send(8'h01); send(8'h2f); send(8'h31); send(8'h09); send(8'hf5); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h5d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0c); send(8'h0a); send(8'h0c); send(8'h12); send(8'h04); send(8'h01); send(8'h01); send(8'h0d); send(8'h0a); send(8'h19); send(8'h2a); send(8'h1b); send(8'h16); send(8'h26); send(8'h64); send(8'h42); send(8'h92); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'he3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected e3", b); end
        recv(b); if (b !== 8'h59) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 59", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd6); send(8'hdd); send(8'h29); send(8'h2c); send(8'h00); send(8'hf0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hf8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 08", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h15); send(8'h14); send(8'h16); send(8'h1e); send(8'h28); send(8'h27); send(8'h27); send(8'h16); send(8'h12); send(8'h25); send(8'h2d); send(8'h6c); send(8'h27); send(8'h26); send(8'h26); send(8'h1b); send(8'h48); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2d", b); end
        recv(b); if (b !== 8'he0) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hff); send(8'hff); send(8'h20); send(8'h20); send(8'h08); send(8'h09); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h4f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 07", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h19); send(8'h2c); send(8'h20); send(8'h21); send(8'h19); send(8'h12); send(8'h10); send(8'h3c); send(8'h24); send(8'h1d); send(8'h1d); send(8'h1f); send(8'h19); send(8'h13); send(8'h11); send(8'h13); send(8'hcb); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h1d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 1d", b); end
        recv(b); if (b !== 8'hf2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h04); send(8'h01); send(8'h2f); send(8'h2c); send(8'h0d); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h75); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hf6) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected f6", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 09", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h74); send(8'h5b); send(8'h55); send(8'h73); send(8'h26); send(8'h16); send(8'h12); send(8'h12); send(8'h14); send(8'h1a); send(8'h2e); send(8'h3c); send(8'h0e); send(8'h06); send(8'h04); send(8'h16); send(8'hbe); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 17", b); end
        recv(b); if (b !== 8'he3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h2c); send(8'h4e); send(8'h86); send(8'h4f); send(8'hf8); send(8'h04); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h4b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h26); send(8'h31); send(8'h19); send(8'h79); send(8'h03); send(8'h2f); send(8'h08); send(8'h70); send(8'h53); send(8'h35); send(8'h65); send(8'h2f); send(8'h3b); send(8'h2e); send(8'h61); send(8'h07); send(8'h81); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h08) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 08", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h21); send(8'hc9); send(8'h7a); send(8'h8e); send(8'hc7); send(8'he2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h9b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h46); send(8'h23); send(8'h7c); send(8'h1d); send(8'h33); send(8'h07); send(8'h3f); send(8'h45); send(8'h60); send(8'h38); send(8'h1f); send(8'h03); send(8'h74); send(8'h13); send(8'h62); send(8'h75); send(8'hd9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h64) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 64", b); end
        recv(b); if (b !== 8'he9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h12); send(8'he9); send(8'ha2); send(8'h8c); send(8'h81); send(8'h8d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h37); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h97) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 97", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h29); send(8'h11); send(8'h58); send(8'h2f); send(8'h04); send(8'h79); send(8'h74); send(8'h0e); send(8'h5d); send(8'h34); send(8'h08); send(8'h66); send(8'h6d); send(8'h02); send(8'h0d); send(8'h08); send(8'h44); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h44) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 44", b); end
        recv(b); if (b !== 8'h6a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 6a", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'ha6); send(8'h7f); send(8'hb1); send(8'h27); send(8'h40); send(8'hbc); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hf9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7a); send(8'h77); send(8'h6b); send(8'h57); send(8'h0b); send(8'h21); send(8'h42); send(8'h3d); send(8'h0d); send(8'h1f); send(8'h59); send(8'h72); send(8'h0d); send(8'h79); send(8'h28); send(8'h09); send(8'h0d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'had) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ad", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hc8); send(8'hef); send(8'hc4); send(8'h79); send(8'hae); send(8'h65); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h07); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h75); send(8'h43); send(8'h54); send(8'h17); send(8'h74); send(8'h33); send(8'h2f); send(8'h5e); send(8'h60); send(8'h5b); send(8'h1d); send(8'h18); send(8'h48); send(8'h2a); send(8'h04); send(8'h36); send(8'hf4); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h6f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 6f", b); end
        recv(b); if (b !== 8'h22) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 22", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h4c); send(8'h58); send(8'h9e); send(8'he5); send(8'h21); send(8'hfe); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h46); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h63); send(8'h31); send(8'h34); send(8'h57); send(8'h7c); send(8'h64); send(8'h12); send(8'h2a); send(8'h44); send(8'h38); send(8'h1d); send(8'h08); send(8'h53); send(8'h2e); send(8'h28); send(8'h79); send(8'hff); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h21) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 21", b); end
        recv(b); if (b !== 8'h49) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 49", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h2a); send(8'h2d); send(8'h2a); send(8'h90); send(8'h75); send(8'h0e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h94); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h95) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 95", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h6a); send(8'h40); send(8'h74); send(8'h47); send(8'h75); send(8'h4d); send(8'h2d); send(8'h48); send(8'h58); send(8'h66); send(8'h7c); send(8'h21); send(8'h0d); send(8'h28); send(8'h49); send(8'h71); send(8'he7); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h62) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 62", b); end
        recv(b); if (b !== 8'hde) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected de", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h67); send(8'hc6); send(8'hdd); send(8'h61); send(8'hb0); send(8'h91); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hac); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h58) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 58", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h74); send(8'h3f); send(8'h05); send(8'h7a); send(8'h1d); send(8'h11); send(8'h1c); send(8'h64); send(8'h44); send(8'h3c); send(8'h2c); send(8'h3c); send(8'h5b); send(8'h70); send(8'h79); send(8'h10); send(8'h1d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5d", b); end
        recv(b); if (b !== 8'hbf) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected bf", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'he0); send(8'h2e); send(8'ha0); send(8'h5e); send(8'hd7); send(8'hba); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h9d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hb5) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected b5", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5e); send(8'h41); send(8'h2f); send(8'h1f); send(8'h08); send(8'h2b); send(8'h1d); send(8'h68); send(8'h72); send(8'h32); send(8'h31); send(8'h64); send(8'h13); send(8'h01); send(8'h1a); send(8'h7f); send(8'h8c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h52) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 52", b); end
        recv(b); if (b !== 8'hc6) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c6", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0b); send(8'h65); send(8'h62); send(8'h5f); send(8'hcf); send(8'h85); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h85); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h9c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 9c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h38); send(8'h7a); send(8'h04); send(8'h56); send(8'h21); send(8'h19); send(8'h51); send(8'h54); send(8'h64); send(8'h18); send(8'h6b); send(8'h2f); send(8'h07); send(8'h04); send(8'h0b); send(8'h08); send(8'h20); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h41) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 41", b); end
        recv(b); if (b !== 8'haf) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected af", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h47); send(8'h35); send(8'h45); send(8'h81); send(8'h8a); send(8'h01); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hcd); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h53); send(8'h14); send(8'h43); send(8'h17); send(8'h60); send(8'h6b); send(8'h6b); send(8'h1f); send(8'h38); send(8'h69); send(8'h67); send(8'h00); send(8'h55); send(8'h07); send(8'h51); send(8'h07); send(8'hd3); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5e", b); end
        recv(b); if (b !== 8'hd3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd6); send(8'hf0); send(8'h6e); send(8'hb4); send(8'h07); send(8'hd3); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hc2); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4a); send(8'h77); send(8'h34); send(8'h68); send(8'h25); send(8'h01); send(8'h42); send(8'h77); send(8'h5c); send(8'h1c); send(8'h21); send(8'h21); send(8'h48); send(8'h4a); send(8'h4c); send(8'h1a); send(8'hef); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h43) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 43", b); end
        recv(b); if (b !== 8'hc7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hcc); send(8'h4e); send(8'ha8); send(8'hd1); send(8'h9f); send(8'ha7); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hd9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h38) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 38", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5e); send(8'h7c); send(8'h1a); send(8'h2e); send(8'h3a); send(8'h49); send(8'h71); send(8'h49); send(8'h7c); send(8'h24); send(8'h54); send(8'h5e); send(8'h6b); send(8'h7f); send(8'h3c); send(8'h4c); send(8'h24); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h57) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 57", b); end
        recv(b); if (b !== 8'he9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hc8); send(8'h33); send(8'h14); send(8'hf3); send(8'hac); send(8'h4c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hfa); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'ha0) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected a0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5f); send(8'h0a); send(8'h5c); send(8'h67); send(8'h47); send(8'h55); send(8'h66); send(8'h3e); send(8'h08); send(8'h53); send(8'h4e); send(8'h21); send(8'h36); send(8'h26); send(8'h0f); send(8'h41); send(8'he3); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0d", b); end
        recv(b); if (b !== 8'ha0) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected a0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h4c); send(8'hbd); send(8'h90); send(8'hd2); send(8'ha6); send(8'h4c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h5d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h35); send(8'h08); send(8'h24); send(8'h4b); send(8'h07); send(8'h17); send(8'h22); send(8'h20); send(8'h7f); send(8'h73); send(8'h2b); send(8'h4b); send(8'h38); send(8'h1f); send(8'h14); send(8'h59); send(8'h39); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3d", b); end
        recv(b); if (b !== 8'hb3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h05); send(8'h02); send(8'hcb); send(8'h02); send(8'h77); send(8'hbd); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h9c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 9c", b); end
        recv(b); if (b !== 8'h7c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5b); send(8'h7f); send(8'h2d); send(8'h72); send(8'h76); send(8'h66); send(8'h68); send(8'h2a); send(8'h4c); send(8'h4a); send(8'h35); send(8'h4a); send(8'h39); send(8'h0b); send(8'h37); send(8'h58); send(8'hd0); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5b", b); end
        recv(b); if (b !== 8'h5b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 5b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h44); send(8'h84); send(8'hd1); send(8'h6e); send(8'h5f); send(8'h96); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hfc); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h6b); send(8'h42); send(8'h02); send(8'h42); send(8'h30); send(8'h5e); send(8'h55); send(8'h09); send(8'h78); send(8'h1b); send(8'h43); send(8'h7e); send(8'h0b); send(8'h26); send(8'h65); send(8'h20); send(8'he8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h41) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 41", b); end
        recv(b); if (b !== 8'h0c) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 0c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h57); send(8'h58); send(8'hf4); send(8'hde); send(8'h7a); send(8'h73); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h6e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h42) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 42", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h51); send(8'h09); send(8'h12); send(8'h27); send(8'h40); send(8'h47); send(8'h39); send(8'h05); send(8'h4a); send(8'h24); send(8'h36); send(8'h20); send(8'h02); send(8'h13); send(8'h2d); send(8'h65); send(8'hc4); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3b", b); end
        recv(b); if (b !== 8'h1b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 1b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h2d); send(8'he6); send(8'hb6); send(8'h6f); send(8'hc5); send(8'h0e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h0b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h69); send(8'h7b); send(8'h24); send(8'h75); send(8'h35); send(8'h38); send(8'h1c); send(8'h08); send(8'h63); send(8'h2c); send(8'h54); send(8'h43); send(8'h3a); send(8'h30); send(8'h0f); send(8'h5d); send(8'h0b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h22) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 22", b); end
        recv(b); if (b !== 8'hd4) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d4", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h2d); send(8'hbe); send(8'hd1); send(8'h3e); send(8'hb3); send(8'h2c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hd9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h72); send(8'h5f); send(8'h3c); send(8'h72); send(8'h7f); send(8'h3c); send(8'h10); send(8'h1e); send(8'h54); send(8'h74); send(8'h3a); send(8'h71); send(8'h0d); send(8'h10); send(8'h3b); send(8'h1b); send(8'h4f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0c) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0c", b); end
        recv(b); if (b !== 8'h34) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 34", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h71); send(8'h2f); send(8'h25); send(8'hf7); send(8'h77); send(8'hb9); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hec); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h14) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 14", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h26); send(8'h54); send(8'h77); send(8'h69); send(8'h20); send(8'h7a); send(8'h01); send(8'h02); send(8'h6d); send(8'h18); send(8'h67); send(8'h36); send(8'h48); send(8'h46); send(8'h46); send(8'h63); send(8'h51); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'ha9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected a9", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hdb); send(8'h24); send(8'h27); send(8'h9c); send(8'haa); send(8'h31); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h9d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5a); send(8'h47); send(8'h6b); send(8'h42); send(8'h0b); send(8'h1e); send(8'h01); send(8'h53); send(8'h1f); send(8'h4a); send(8'h08); send(8'h79); send(8'h69); send(8'h18); send(8'h48); send(8'h0f); send(8'h8e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 0f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h57); send(8'h23); send(8'h6f); send(8'he1); send(8'hd5); send(8'h4c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'heb); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h58); send(8'h2d); send(8'h49); send(8'h29); send(8'h43); send(8'h39); send(8'h30); send(8'h15); send(8'h1c); send(8'h5a); send(8'h71); send(8'h69); send(8'h4c); send(8'h00); send(8'h65); send(8'h74); send(8'h2e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3b) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3b", b); end
        recv(b); if (b !== 8'hc9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h8b); send(8'hb2); send(8'hb2); send(8'he4); send(8'ha9); send(8'h4c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hc8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h78) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 78", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h27); send(8'h0b); send(8'h1c); send(8'h27); send(8'h2f); send(8'h3e); send(8'h2b); send(8'h36); send(8'h2f); send(8'h1b); send(8'h4f); send(8'h5d); send(8'h4b); send(8'h6b); send(8'h13); send(8'h1d); send(8'h20); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h43) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 43", b); end
        recv(b); if (b !== 8'hd2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h58); send(8'he2); send(8'h88); send(8'h36); send(8'h9c); send(8'h1d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hb1); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hc7) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected c7", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h14); send(8'h15); send(8'h25); send(8'h42); send(8'h1a); send(8'h13); send(8'h00); send(8'h78); send(8'h27); send(8'h6c); send(8'h4d); send(8'h6a); send(8'h03); send(8'h34); send(8'h63); send(8'h64); send(8'h7e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 0f", b); end
        recv(b); if (b !== 8'h69) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 69", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hac); send(8'h70); send(8'h2d); send(8'h7d); send(8'h1e); send(8'h39); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h1d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h1a); send(8'h32); send(8'h78); send(8'h3a); send(8'h63); send(8'h0d); send(8'h56); send(8'h04); send(8'h55); send(8'h55); send(8'h16); send(8'h18); send(8'h1f); send(8'h7a); send(8'h77); send(8'h48); send(8'hf9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h47) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 47", b); end
        recv(b); if (b !== 8'hfd) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected fd", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'he0); send(8'h4f); send(8'h9d); send(8'ha7); send(8'hdc); send(8'h36); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h85); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h73); send(8'h49); send(8'h4c); send(8'h72); send(8'h2d); send(8'h26); send(8'h4d); send(8'h01); send(8'h2c); send(8'h1c); send(8'h01); send(8'h3a); send(8'h46); send(8'h13); send(8'h48); send(8'h23); send(8'h63); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2f", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 28", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfc); send(8'h59); send(8'h71); send(8'he7); send(8'hed); send(8'h0e); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'ha8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h91) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 91", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h14); send(8'h5e); send(8'h3a); send(8'h30); send(8'h78); send(8'h2b); send(8'h6d); send(8'h1d); send(8'h4f); send(8'h44); send(8'h15); send(8'h7f); send(8'h7b); send(8'h15); send(8'h2d); send(8'h6b); send(8'h59); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h52) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 52", b); end
        recv(b); if (b !== 8'h27) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 27", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h25); send(8'hfb); send(8'h1a); send(8'h75); send(8'h3c); send(8'hd1); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hbc); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hac) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ac", b); end
        recv(b); if (b !== 8'h74) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 74", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0c); send(8'h63); send(8'h25); send(8'h4c); send(8'h3f); send(8'h45); send(8'h24); send(8'h42); send(8'h43); send(8'h0d); send(8'h5d); send(8'h48); send(8'h3c); send(8'h7e); send(8'h1f); send(8'h5d); send(8'hf6); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h23) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 23", b); end
        recv(b); if (b !== 8'he4) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e4", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hed); send(8'he7); send(8'ha7); send(8'h81); send(8'h4a); send(8'hec); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h32); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hcb) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected cb", b); end
        recv(b); if (b !== 8'h60) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 60", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h16); send(8'h3b); send(8'h71); send(8'h38); send(8'h37); send(8'h6f); send(8'h27); send(8'h00); send(8'h05); send(8'h19); send(8'h47); send(8'h7a); send(8'h7a); send(8'h53); send(8'h25); send(8'h69); send(8'h02); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hda) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected da", b); end
        recv(b); if (b !== 8'hb7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hda); send(8'h22); send(8'h10); send(8'h6f); send(8'h1d); send(8'h6c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h04); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ff", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2f); send(8'h44); send(8'h65); send(8'h05); send(8'h43); send(8'h44); send(8'h1f); send(8'h50); send(8'h5b); send(8'h0b); send(8'h78); send(8'h3d); send(8'h59); send(8'h78); send(8'h6b); send(8'h07); send(8'h32); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 13", b); end
        recv(b); if (b !== 8'he8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected e8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h14); send(8'hd4); send(8'hd3); send(8'h7d); send(8'h16); send(8'hb0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hfe); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h4b) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 4b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h41); send(8'h05); send(8'h7d); send(8'h0d); send(8'h0e); send(8'h57); send(8'h32); send(8'h72); send(8'h27); send(8'h13); send(8'h3f); send(8'h6c); send(8'h4d); send(8'h1c); send(8'h5e); send(8'h44); send(8'hca); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 28", b); end
        recv(b); if (b !== 8'hed) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ed", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h54); send(8'h52); send(8'h83); send(8'ha9); send(8'h31); send(8'he8); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'heb); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h50); send(8'h61); send(8'h5c); send(8'h0f); send(8'h09); send(8'h3d); send(8'h33); send(8'h6e); send(8'h19); send(8'h2d); send(8'h1b); send(8'h66); send(8'h2a); send(8'h3a); send(8'h62); send(8'h78); send(8'h09); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h56) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 56", b); end
        recv(b); if (b !== 8'hf7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd7); send(8'h93); send(8'hb1); send(8'h5b); send(8'h55); send(8'h54); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h1f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h11); send(8'h33); send(8'h65); send(8'h69); send(8'h66); send(8'h09); send(8'h54); send(8'h2b); send(8'h1a); send(8'h12); send(8'h7d); send(8'h33); send(8'h58); send(8'h33); send(8'h77); send(8'h1e); send(8'hfd); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h23) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 23", b); end
        recv(b); if (b !== 8'haa) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected aa", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h12); send(8'ha4); send(8'hd3); send(8'h07); send(8'h7e); send(8'hc2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hd0); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h70); send(8'h35); send(8'h6c); send(8'h57); send(8'h53); send(8'h49); send(8'h0b); send(8'h1f); send(8'h0e); send(8'h5b); send(8'h13); send(8'h5a); send(8'h00); send(8'h35); send(8'h62); send(8'h3a); send(8'hd6); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hea) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ea", b); end
        recv(b); if (b !== 8'h27) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 27", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0c); send(8'hfe); send(8'h01); send(8'h0e); send(8'h34); send(8'h9c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'he9); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hc2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected c2", b); end
        recv(b); if (b !== 8'h48) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 48", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7c); send(8'h16); send(8'h33); send(8'h6a); send(8'h54); send(8'h2d); send(8'h35); send(8'h25); send(8'h63); send(8'h76); send(8'h47); send(8'h27); send(8'h00); send(8'h19); send(8'h6d); send(8'h30); send(8'h08); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h56) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 56", b); end
        recv(b); if (b !== 8'hf3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7b); send(8'h5d); send(8'h44); send(8'hc8); send(8'hf1); send(8'hf3); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hc8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7a); send(8'h42); send(8'h60); send(8'h4e); send(8'h5c); send(8'h32); send(8'h3e); send(8'h57); send(8'h31); send(8'h02); send(8'h1f); send(8'h76); send(8'h16); send(8'h3b); send(8'h3e); send(8'h39); send(8'h1e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hfe) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected fe", b); end
        recv(b); if (b !== 8'h0f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 0f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hcf); send(8'h8f); send(8'h3e); send(8'h81); send(8'h43); send(8'hb2); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h12); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h53); send(8'h39); send(8'h6b); send(8'h23); send(8'h49); send(8'h68); send(8'h7c); send(8'h39); send(8'h67); send(8'h0c); send(8'h49); send(8'h2c); send(8'h6d); send(8'h3e); send(8'h36); send(8'h2e); send(8'h78); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h1a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 1a", b); end
        recv(b); if (b !== 8'h34) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 34", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h24); send(8'hd8); send(8'hbd); send(8'h6d); send(8'hfa); send(8'h63); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h83); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 09", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2a); send(8'h0d); send(8'h3d); send(8'h71); send(8'h43); send(8'h13); send(8'h6d); send(8'h5d); send(8'h04); send(8'h36); send(8'h53); send(8'h3f); send(8'h2c); send(8'h56); send(8'h79); send(8'h02); send(8'hcf); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h12) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 12", b); end
        recv(b); if (b !== 8'ha2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected a2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hb1); send(8'hfb); send(8'hd9); send(8'hf4); send(8'h84); send(8'h2b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h28); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h10) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 10", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h29); send(8'h3e); send(8'h12); send(8'h3a); send(8'h36); send(8'h36); send(8'h53); send(8'h00); send(8'h3a); send(8'h01); send(8'h59); send(8'h3e); send(8'h1a); send(8'h3a); send(8'h77); send(8'h2a); send(8'h3a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ff", b); end
        recv(b); if (b !== 8'hac) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ac", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd8); send(8'h5b); send(8'hb7); send(8'hd7); send(8'h8c); send(8'h4b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h98); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h41) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 41", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h25); send(8'h0e); send(8'h41); send(8'h2e); send(8'h78); send(8'h56); send(8'h3f); send(8'h68); send(8'h63); send(8'h61); send(8'h54); send(8'h00); send(8'h00); send(8'h2b); send(8'h4c); send(8'h3e); send(8'he5); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h7d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 7d", b); end
        recv(b); if (b !== 8'h06) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 06", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h09); send(8'he6); send(8'h6a); send(8'h18); send(8'h76); send(8'h3d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h24); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h23) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 23", b); end
        recv(b); if (b !== 8'hcd) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected cd", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h51); send(8'h68); send(8'h5b); send(8'h48); send(8'h6b); send(8'h66); send(8'h7a); send(8'h58); send(8'h5a); send(8'h09); send(8'h72); send(8'h7d); send(8'h7e); send(8'h47); send(8'h26); send(8'h4d); send(8'h8a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h13) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 13", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 07", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h16); send(8'h00); send(8'hb4); send(8'h31); send(8'h4a); send(8'h32); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h77); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h65); send(8'h21); send(8'h0f); send(8'h73); send(8'h60); send(8'h7f); send(8'h7c); send(8'h2b); send(8'h31); send(8'h3e); send(8'h05); send(8'h08); send(8'h68); send(8'h61); send(8'h0e); send(8'h52); send(8'h34); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h52) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 52", b); end
        recv(b); if (b !== 8'h49) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 49", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hea); send(8'h82); send(8'h3c); send(8'h8a); send(8'h4d); send(8'ha7); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h26); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h53); send(8'h1d); send(8'h79); send(8'h6a); send(8'h1a); send(8'h46); send(8'h45); send(8'h76); send(8'h46); send(8'h68); send(8'h73); send(8'h0c); send(8'h03); send(8'h1e); send(8'h0b); send(8'h6c); send(8'h34); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'hd2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hcf); send(8'hb7); send(8'h0a); send(8'hb4); send(8'hc2); send(8'h8d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h93); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he1) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e1", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h79); send(8'h04); send(8'h5e); send(8'h10); send(8'h32); send(8'h75); send(8'h21); send(8'h67); send(8'h17); send(8'h20); send(8'h25); send(8'h2b); send(8'h5e); send(8'h04); send(8'h7b); send(8'h10); send(8'h8f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h39) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 39", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7b); send(8'hb8); send(8'hb1); send(8'h1a); send(8'ha5); send(8'h62); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h05); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7f); send(8'h01); send(8'h61); send(8'h4b); send(8'h3e); send(8'h4e); send(8'h2b); send(8'h12); send(8'h64); send(8'h6a); send(8'h07); send(8'h3e); send(8'h46); send(8'h4c); send(8'h4a); send(8'h54); send(8'h39); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h43) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 43", b); end
        recv(b); if (b !== 8'h44) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 44", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h48); send(8'hda); send(8'he7); send(8'hde); send(8'h3c); send(8'heb); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h0e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h2b) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 2b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h4b); send(8'h1a); send(8'h19); send(8'h66); send(8'h72); send(8'h34); send(8'h08); send(8'h3f); send(8'h14); send(8'h10); send(8'h67); send(8'h20); send(8'h1e); send(8'h3a); send(8'h7a); send(8'h5c); send(8'hab); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hda) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected da", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hc9); send(8'h2e); send(8'ha4); send(8'h49); send(8'hed); send(8'h70); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h41); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h3c) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 3c", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h6f); send(8'h3a); send(8'h05); send(8'h47); send(8'h6b); send(8'h60); send(8'h24); send(8'h33); send(8'h26); send(8'h02); send(8'h0b); send(8'h47); send(8'h28); send(8'h78); send(8'h65); send(8'h04); send(8'h9b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'h37) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 37", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hc3); send(8'he0); send(8'h5f); send(8'h35); send(8'h8b); send(8'hd8); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h9a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h47) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 47", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h65); send(8'h3b); send(8'h5f); send(8'h53); send(8'h7a); send(8'h3e); send(8'h17); send(8'h0d); send(8'h20); send(8'h41); send(8'h07); send(8'h0a); send(8'h02); send(8'h08); send(8'h2c); send(8'h2b); send(8'h02); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h20) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 20", b); end
        recv(b); if (b !== 8'h50) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 50", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h85); send(8'h53); send(8'heb); send(8'hbb); send(8'h3a); send(8'h5f); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h17); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h48) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 48", b); end
        recv(b); if (b !== 8'he3) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected e3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0d); send(8'h16); send(8'h36); send(8'h40); send(8'h46); send(8'h78); send(8'h0e); send(8'h1b); send(8'h08); send(8'h7e); send(8'h5e); send(8'h2c); send(8'h06); send(8'h6a); send(8'h1a); send(8'h42); send(8'h5d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 07", b); end
        recv(b); if (b !== 8'h8d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 8d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h9b); send(8'h01); send(8'hde); send(8'h39); send(8'h6e); send(8'h09); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h2a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h34); send(8'h63); send(8'h5e); send(8'h6e); send(8'h01); send(8'h6b); send(8'h41); send(8'h12); send(8'h65); send(8'h72); send(8'h48); send(8'h0f); send(8'h78); send(8'h5e); send(8'h40); send(8'h05); send(8'h6c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h52) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 52", b); end
        recv(b); if (b !== 8'hbf) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected bf", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h40); send(8'hd1); send(8'h14); send(8'hff); send(8'h3b); send(8'h8d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hec); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2d); send(8'h26); send(8'h78); send(8'h10); send(8'h71); send(8'h4f); send(8'h64); send(8'h28); send(8'h45); send(8'h48); send(8'h26); send(8'h1b); send(8'h59); send(8'h33); send(8'h7a); send(8'h73); send(8'h6f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h59) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 59", b); end
        recv(b); if (b !== 8'h3c) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 3c", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hbd); send(8'h8b); send(8'h7a); send(8'h08); send(8'hfd); send(8'hfa); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hc1); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h05) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 05", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h19); send(8'h4c); send(8'h5c); send(8'h3e); send(8'h21); send(8'h5c); send(8'h67); send(8'h7f); send(8'h1e); send(8'h2a); send(8'h48); send(8'h0e); send(8'h36); send(8'h1e); send(8'h3c); send(8'h14); send(8'ha5); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h50) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 50", b); end
        recv(b); if (b !== 8'h2e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 2e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h89); send(8'h55); send(8'h58); send(8'h86); send(8'h1f); send(8'h0f); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hea); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2c); send(8'h33); send(8'h0d); send(8'h5e); send(8'h2a); send(8'h62); send(8'h67); send(8'h0d); send(8'h5c); send(8'h14); send(8'h15); send(8'h2e); send(8'h07); send(8'h6c); send(8'h69); send(8'h3d); send(8'h97); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h3f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 3f", b); end
        recv(b); if (b !== 8'h58) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 58", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'he2); send(8'hfe); send(8'h61); send(8'h19); send(8'hfd); send(8'h3b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h92); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h29) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 29", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h41); send(8'h45); send(8'h5d); send(8'h25); send(8'h48); send(8'h46); send(8'h58); send(8'h4d); send(8'h1e); send(8'h2b); send(8'h7d); send(8'h4c); send(8'h70); send(8'h60); send(8'h07); send(8'h2d); send(8'h52); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h54) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 54", b); end
        recv(b); if (b !== 8'hf0) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h31); send(8'h06); send(8'h54); send(8'h10); send(8'h1e); send(8'hfe); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hb7); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hcf) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected cf", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0c); send(8'h3a); send(8'h6d); send(8'h10); send(8'h2e); send(8'h21); send(8'h35); send(8'h05); send(8'h42); send(8'h07); send(8'h56); send(8'h0a); send(8'h03); send(8'h72); send(8'h48); send(8'h5d); send(8'h10); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h27) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 27", b); end
        recv(b); if (b !== 8'hb8) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h17); send(8'h1d); send(8'h66); send(8'hc0); send(8'hdd); send(8'h0d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h44); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h37); send(8'h4a); send(8'h4a); send(8'h66); send(8'h18); send(8'h16); send(8'h4f); send(8'h2d); send(8'h73); send(8'h4a); send(8'h6c); send(8'h6d); send(8'h4d); send(8'h45); send(8'h09); send(8'h10); send(8'h1d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5f", b); end
        recv(b); if (b !== 8'ha3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected a3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd7); send(8'h2c); send(8'h53); send(8'hb1); send(8'h8f); send(8'h7d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h13); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5a); send(8'h05); send(8'h5b); send(8'h04); send(8'h4f); send(8'h60); send(8'h48); send(8'h72); send(8'h55); send(8'h12); send(8'h53); send(8'h67); send(8'h37); send(8'h05); send(8'h3b); send(8'h6a); send(8'h2a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2e", b); end
        recv(b); if (b !== 8'h14) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 14", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h02); send(8'h3f); send(8'h42); send(8'h74); send(8'h89); send(8'hcb); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h4b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h8d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 8d", b); end
        recv(b); if (b !== 8'hba) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected ba", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h3d); send(8'h59); send(8'h7a); send(8'h3c); send(8'h46); send(8'h3d); send(8'h4b); send(8'h1c); send(8'h7a); send(8'h77); send(8'h5f); send(8'h22); send(8'h00); send(8'h21); send(8'h43); send(8'h62); send(8'h6f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5c) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5c", b); end
        recv(b); if (b !== 8'hc5) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c5", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7b); send(8'hf2); send(8'he6); send(8'hc3); send(8'h86); send(8'h8c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h28); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h58); send(8'h49); send(8'h00); send(8'h42); send(8'h32); send(8'h49); send(8'h65); send(8'h0e); send(8'h34); send(8'h0d); send(8'h4e); send(8'h7d); send(8'h60); send(8'h59); send(8'h1e); send(8'h4e); send(8'h03); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2e", b); end
        recv(b); if (b !== 8'hdc) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected dc", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h79); send(8'h85); send(8'ha4); send(8'hbf); send(8'hc9); send(8'h5c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h86); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h1e) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 1e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h0b); send(8'h47); send(8'h1e); send(8'h1e); send(8'h11); send(8'h14); send(8'h76); send(8'h4a); send(8'h4b); send(8'h01); send(8'h41); send(8'h03); send(8'h0c); send(8'h2b); send(8'h11); send(8'h4a); send(8'h96); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hf7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected f7", b); end
        recv(b); if (b !== 8'h9f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 9f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hd3); send(8'haa); send(8'he5); send(8'h30); send(8'hf3); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h45); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7d); send(8'h76); send(8'h52); send(8'h39); send(8'h5c); send(8'h27); send(8'h37); send(8'h7a); send(8'h01); send(8'h26); send(8'h77); send(8'h3d); send(8'h6a); send(8'h3d); send(8'h32); send(8'h05); send(8'h6c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hed) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ed", b); end
        recv(b); if (b !== 8'hae) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected ae", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h9f); send(8'h91); send(8'hfe); send(8'hb2); send(8'h16); send(8'h2d); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h23); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h24) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 24", b); end
        recv(b); if (b !== 8'h91) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 91", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h30); send(8'h0d); send(8'h24); send(8'h01); send(8'h3d); send(8'h65); send(8'h27); send(8'h30); send(8'h5e); send(8'h57); send(8'h7f); send(8'h39); send(8'h0f); send(8'h3f); send(8'h25); send(8'h6e); send(8'haa); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h4d) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 4d", b); end
        recv(b); if (b !== 8'h0e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 0e", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'he2); send(8'h00); send(8'h8f); send(8'h0d); send(8'hae); send(8'hf4); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h20); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h62); send(8'h32); send(8'h5b); send(8'h0d); send(8'h08); send(8'h55); send(8'h05); send(8'h03); send(8'h26); send(8'h41); send(8'h4f); send(8'h2f); send(8'h73); send(8'h36); send(8'h1b); send(8'h5d); send(8'h68); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hd7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected d7", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h9c); send(8'hc6); send(8'heb); send(8'hfd); send(8'h88); send(8'h6c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h3e); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h24) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 24", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h77); send(8'h6b); send(8'h20); send(8'h7b); send(8'h3c); send(8'h63); send(8'h25); send(8'h68); send(8'h2f); send(8'h77); send(8'h6f); send(8'h31); send(8'h28); send(8'h2b); send(8'h1e); send(8'h03); send(8'h64); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h6e) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 6e", b); end
        recv(b); if (b !== 8'hdf) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected df", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hec); send(8'hb4); send(8'hb3); send(8'h3b); send(8'hf0); send(8'hc1); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h3f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h5f); send(8'h3a); send(8'h78); send(8'h07); send(8'h16); send(8'h1b); send(8'h22); send(8'h34); send(8'h56); send(8'h34); send(8'h75); send(8'h61); send(8'h43); send(8'h3b); send(8'h37); send(8'h5a); send(8'h0f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h49) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 49", b); end
        recv(b); if (b !== 8'haf) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected af", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hf3); send(8'hb2); send(8'haa); send(8'hd3); send(8'h76); send(8'h98); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h30); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h5a) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 5a", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h14); send(8'h02); send(8'h73); send(8'h5c); send(8'h0e); send(8'h61); send(8'h76); send(8'h01); send(8'h30); send(8'h2c); send(8'h40); send(8'h51); send(8'h0f); send(8'h11); send(8'h2c); send(8'h67); send(8'h6c); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h39) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 39", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 07", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0c); send(8'h6f); send(8'hf6); send(8'hde); send(8'h0f); send(8'had); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h0b); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'hd9) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected d9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h32); send(8'h7c); send(8'h16); send(8'h64); send(8'h2a); send(8'h4f); send(8'h20); send(8'h64); send(8'h0d); send(8'h78); send(8'h66); send(8'h7a); send(8'h63); send(8'h2a); send(8'h15); send(8'h52); send(8'h7f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2a", b); end
        recv(b); if (b !== 8'hc1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected c1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h32); send(8'h81); send(8'h11); send(8'h90); send(8'h86); send(8'hb7); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h91); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h04); send(8'h0c); send(8'h7e); send(8'h75); send(8'h0a); send(8'h07); send(8'h0a); send(8'h24); send(8'h65); send(8'h49); send(8'h16); send(8'h1c); send(8'h02); send(8'h35); send(8'h32); send(8'h2c); send(8'hb8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'he9) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected e9", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 01", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h38); send(8'heb); send(8'hec); send(8'h1a); send(8'h92); send(8'h7b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h36); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h67) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 67", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h38); send(8'h55); send(8'h01); send(8'h42); send(8'h27); send(8'h6a); send(8'h36); send(8'h4f); send(8'h2e); send(8'h5c); send(8'h79); send(8'h02); send(8'h2b); send(8'h56); send(8'h0a); send(8'h74); send(8'heb); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h66) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 66", b); end
        recv(b); if (b !== 8'hf3) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected f3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hfc); send(8'h64); send(8'h41); send(8'hbe); send(8'hce); send(8'h1c); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h49); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 81", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h16); send(8'h11); send(8'h42); send(8'h64); send(8'h7a); send(8'h64); send(8'h65); send(8'h0a); send(8'h09); send(8'h4e); send(8'h61); send(8'h27); send(8'h78); send(8'h2f); send(8'h47); send(8'h7f); send(8'h67); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hef) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected ef", b); end
        recv(b); if (b !== 8'hb7) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected b7", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h57); send(8'h6b); send(8'hfd); send(8'h9a); send(8'h7e); send(8'h5a); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h31); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'he0) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected e0", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h66); send(8'h49); send(8'h66); send(8'h3d); send(8'h40); send(8'h66); send(8'h76); send(8'h32); send(8'h2d); send(8'h10); send(8'h09); send(8'h7d); send(8'h3b); send(8'h14); send(8'h6c); send(8'h73); send(8'h92); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2a) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 2a", b); end
        recv(b); if (b !== 8'h58) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 58", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h37); send(8'he5); send(8'ha3); send(8'h48); send(8'hb5); send(8'hd3); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h8f); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h7d); send(8'h7d); send(8'h73); send(8'h3b); send(8'h56); send(8'h0f); send(8'h73); send(8'h3a); send(8'h2e); send(8'h45); send(8'h16); send(8'h64); send(8'h68); send(8'h7f); send(8'h19); send(8'h1f); send(8'hc7); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h5f) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 5f", b); end
        recv(b); if (b !== 8'h07) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 07", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h5e); send(8'h20); send(8'hcd); send(8'h02); send(8'h1d); send(8'h9b); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h05); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h81) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 81", b); end
        recv(b); if (b !== 8'h66) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 66", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h2d); send(8'h04); send(8'h18); send(8'h7d); send(8'h59); send(8'h00); send(8'h4e); send(8'h7b); send(8'h09); send(8'h72); send(8'h0a); send(8'h73); send(8'h7e); send(8'h33); send(8'h35); send(8'h19); send(8'he0); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h30) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected 30", b); end
        recv(b); if (b !== 8'h19) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected 19", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'hc6); send(8'h42); send(8'h21); send(8'h52); send(8'h3c); send(8'hfc); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'hb3); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hc0) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected c0", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 7f", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h13); send(8'h4c); send(8'h76); send(8'h37); send(8'h3f); send(8'h5a); send(8'h74); send(8'h18); send(8'h01); send(8'h3c); send(8'h48); send(8'h74); send(8'h05); send(8'h4b); send(8'h1c); send(8'h76); send(8'h0d); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'hf2) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 2: got %h expected f2", b); end
        recv(b); if (b !== 8'hd1) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 3: got %h expected d1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 1 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he5); end
      begin
        recv(b); if (b !== 8'he6) begin bad = bad + 1; if (bad < 8) $display("info byte 0: got %h expected e6", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("info byte 1: got %h expected 01", b); end
        recv(b); if (b !== 8'h2b) begin bad = bad + 1; if (bad < 8) $display("info byte 2: got %h expected 2b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 3: got %h expected 00", b); end
        recv(b); if (b !== 8'h6e) begin bad = bad + 1; if (bad < 8) $display("info byte 4: got %h expected 6e", b); end
        recv(b); if (b !== 8'hfe) begin bad = bad + 1; if (bad < 8) $display("info byte 5: got %h expected fe", b); end
        recv(b); if (b !== 8'hae) begin bad = bad + 1; if (bad < 8) $display("info byte 6: got %h expected ae", b); end
        recv(b); if (b !== 8'h82) begin bad = bad + 1; if (bad < 8) $display("info byte 7: got %h expected 82", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("info byte 8: got %h expected 01", b); end
        recv(b); if (b !== 8'h44) begin bad = bad + 1; if (bad < 8) $display("info byte 9: got %h expected 44", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 10: got %h expected 00", b); end
        recv(b); if (b !== 8'h89) begin bad = bad + 1; if (bad < 8) $display("info byte 11: got %h expected 89", b); end
        recv(b); if (b !== 8'hd4) begin bad = bad + 1; if (bad < 8) $display("info byte 12: got %h expected d4", b); end
        recv(b); if (b !== 8'h20) begin bad = bad + 1; if (bad < 8) $display("info byte 13: got %h expected 20", b); end
        recv(b); if (b !== 8'h9d) begin bad = bad + 1; if (bad < 8) $display("info byte 14: got %h expected 9d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 15: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 16: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 17: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 18: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 19: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 20: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 21: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 22: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 23: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 24: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 25: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 26: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 27: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("info byte 28: got %h expected 00", b); end
        recv(b); if (b !== 8'h27) begin bad = bad + 1; if (bad < 8) $display("info byte 29: got %h expected 27", b); end
      end
    join
    fork
      begin send(8'hea); send(8'h00); send(8'h44); send(8'h00); send(8'h00); send(8'h17); send(8'h40); send(8'h0e); send(8'h43); send(8'h10); send(8'h44); send(8'h80); send(8'h1c); send(8'h86); send(8'h80); send(8'h42); send(8'h20); send(8'h00); send(8'h40); send(8'h85); send(8'ha2); send(8'h80); send(8'h1a); send(8'hc0); send(8'h1c); send(8'hce); send(8'h20); send(8'h63); send(8'hf0); send(8'h13); send(8'h40); send(8'h0e); send(8'h87); send(8'h00); send(8'h17); send(8'hc0); send(8'h3c); send(8'h06); send(8'h81); send(8'h03); send(8'h28); send(8'h0d); send(8'h00); send(8'hd6); send(8'h56); send(8'ha0); send(8'h22); send(8'h80); send(8'hbc); send(8'h65); send(8'h41); send(8'h44); send(8'h20); send(8'h0d); send(8'h40); send(8'h06); send(8'ha3); send(8'h30); send(8'hf0); send(8'hbf); send(8'h1c); send(8'h86); send(8'h60); send(8'h04); send(8'hf0); send(8'h0c); send(8'h60); send(8'hfe); send(8'h56); send(8'hd0); send(8'h00); send(8'hc0); send(8'hfc); send(8'had); send(8'hc0); send(8'h04); send(8'h00); send(8'h09); send(8'hc0); send(8'hbd); send(8'hc6); send(8'ha0); send(8'h1e); send(8'hc0); send(8'h3c); send(8'h06); send(8'h40); send(8'h05); send(8'h90); send(8'h00); send(8'h20); send(8'hd6); send(8'hb2); send(8'h70); send(8'h0a); send(8'h80); send(8'h1c); send(8'ha6); send(8'h60); send(8'h05); send(8'he0); send(8'hf8); send(8'h3f); send(8'hd6); send(8'h76); send(8'h80); send(8'he0); send(8'hbf); send(8'h0c); send(8'h26); send(8'h81); send(8'h45); send(8'he0); send(8'h06); send(8'h40); send(8'h0e); send(8'h63); send(8'h40); send(8'hf2); send(8'h7f); send(8'hcc); send(8'h25); send(8'ha1); send(8'h25); send(8'h90); send(8'hff); send(8'h5f); send(8'h06); send(8'hf3); send(8'h70); send(8'h0e); send(8'hc0); send(8'hbb); send(8'h2d); send(8'h81); send(8'h46); send(8'h68); send(8'hf8); send(8'h5f); send(8'hf6); send(8'h92); send(8'hf0); send(8'h05); send(8'h40); send(8'h2b); send(8'h2d); send(8'ha1); send(8'h46); send(8'h68); send(8'h18); send(8'h40); send(8'hfe); send(8'h66); send(8'h40); send(8'h57); send(8'h80); send(8'h1c); send(8'hc6); send(8'h60); send(8'h27); send(8'h70); send(8'hfe); send(8'h5f); send(8'h75); send(8'ha2); send(8'h00); send(8'hf3); send(8'hff); send(8'h0c); send(8'h26); send(8'hc1); send(8'h47); send(8'hc0); send(8'hf1); send(8'hff); send(8'hdd); send(8'h46); send(8'he1); send(8'h35); send(8'h40); send(8'h6b); send(8'h65); send(8'h65); send(8'h48); send(8'h48); send(8'hfa); send(8'h1f); send(8'hd6); send(8'hc6); send(8'h41); send(8'hf7); send(8'hff); send(8'hbb); send(8'hc5); send(8'ha7); send(8'h68); send(8'hb8); send(8'h10); send(8'he0); send(8'hcd); send(8'hc2); send(8'ha2); send(8'h41); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h69); send(8'hb8); send(8'hfc); send(8'h1f); send(8'hee); send(8'h42); send(8'h63); send(8'h07); send(8'h40); send(8'h4b); send(8'h65); send(8'h85); send(8'h69); send(8'h30); send(8'h04); send(8'hc0); send(8'hcd); send(8'h96); send(8'hb1); send(8'h26); send(8'hc0); send(8'h8b); send(8'hcd); send(8'hc7); send(8'h69); send(8'h18); send(8'h00); send(8'he0); send(8'hcd); send(8'h66); send(8'h62); send(8'hfa); send(8'hff); send(8'h9b); send(8'hc5); send(8'he7); send(8'h29); send(8'hc0); send(8'h03); send(8'he0); send(8'hb5); send(8'h96); send(8'h41); send(8'hb4); send(8'h3f); send(8'hbc); send(8'h85); send(8'h00); send(8'h2b); send(8'h50); send(8'h09); send(8'he0); send(8'hdd); send(8'ha6); send(8'h52); send(8'he7); send(8'hff); send(8'h2c); send(8'h0e); send(8'h21); send(8'h4b); send(8'hb0); send(8'hf6); send(8'h1f); send(8'hc6); send(8'h36); send(8'h42); send(8'heb); send(8'hbf); send(8'h9b); send(8'h6d); send(8'h45); send(8'h6b); send(8'h30); send(8'h0f); send(8'he0); send(8'hd5); send(8'hb2); send(8'h53); send(8'hf0); send(8'hff); send(8'h8b); send(8'h65); send(8'ha7); send(8'h2b); send(8'h30); send(8'hfd); send(8'hdf); send(8'hcd); send(8'hb6); send(8'hc3); send(8'h09); send(8'h40); send(8'h8b); send(8'h8c); send(8'h03); send(8'h2d); send(8'h10); send(8'h07); send(8'h00); send(8'hee); send(8'h92); send(8'hf1); send(8'h0e); send(8'h00); send(8'hdc); send(8'h25); send(8'h63); send(8'h2d); send(8'h18); send(8'h01); send(8'ha0); send(8'had); send(8'h56); send(8'hb3); send(8'he8); send(8'h3f); send(8'hcc); send(8'h2d); send(8'hc3); send(8'h4d); send(8'h98); send(8'h03); send(8'hc0); send(8'hbd); send(8'ha6); send(8'h15); send(8'hee); send(8'hbf); send(8'h8b); send(8'hc5); send(8'h4d); send(8'h2e); send(8'h98); send(8'hef); send(8'h9f); send(8'ha5); send(8'hd2); send(8'hc5); send(8'h2f); send(8'h40); send(8'h7b); send(8'hc5); send(8'h0d); send(8'h4f); send(8'hb0); send(8'h09); send(8'ha0); send(8'hb5); send(8'h56); send(8'h44); send(8'h04); send(8'h80); send(8'h8b); send(8'had); send(8'h48); send(8'h2f); send(8'he8); send(8'he4); send(8'hdf); send(8'hcd); send(8'h82); send(8'h04); send(8'h1a); send(8'h40); send(8'h2b); send(8'h65); send(8'he8); send(8'h6f); send(8'hb8); send(8'hd2); send(8'h1f); send(8'h00); send(8'h08); send(8'h50); send(8'h06); send(8'h80); send(8'h9b); send(8'he5); send(8'he9); send(8'h30); send(8'h90); send(8'h23); send(8'h80); send(8'had); send(8'he6); send(8'h73); send(8'h36); send(8'hc0); send(8'h9b); send(8'h85); send(8'h83); send(8'h71); send(8'h10); send(8'hff); send(8'hdf); send(8'ha5); send(8'h52); send(8'h44); send(8'h0c); send(8'hc0); send(8'h8b); send(8'had); send(8'he8); send(8'h31); send(8'hb0); send(8'hff); send(8'hdf); send(8'hcd); send(8'hc2); send(8'h18); send(8'h2a); send(8'h00); send(8'hda); send(8'h44); send(8'h44); send(8'h32); send(8'he0); send(8'he6); send(8'hbf); send(8'had); send(8'he2); send(8'h54); send(8'h3f); send(8'h80); send(8'h9b); send(8'h8d); send(8'h91); send(8'h32); send(8'h80); send(8'hf2); send(8'hdf); send(8'ha5); send(8'ha2); send(8'h97); send(8'h08); send(8'h80); send(8'h7b); send(8'h05); send(8'h2f); send(8'h33); send(8'hf8); send(8'hfe); send(8'hdf); send(8'hcd); send(8'h92); send(8'h95); send(8'hfa); send(8'hbf); send(8'h9b); send(8'had); send(8'h68); send(8'h33); send(8'h08); send(8'hf7); send(8'h1f); send(8'he6); send(8'hc6); send(8'h81); send(8'h1b); send(8'h80); send(8'h8b); send(8'h85); send(8'he9); send(8'h73); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h90); send(8'h3c); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h7b); send(8'hed); send(8'h00); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h8b); send(8'h8d); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hfb); send(8'ha4); send(8'h05); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h0b); send(8'h05); send(8'h0b); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h1a); send(8'ha5); send(8'h0b); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'h05); send(8'h0d); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h0a); send(8'h6d); send(8'h0d); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h7b); send(8'h8d); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h1a); send(8'he5); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h2b); send(8'h85); send(8'h12); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'h25); send(8'h13); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h5b); send(8'h65); send(8'h13); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h60); send(8'h2c); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'h80); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'hba); send(8'h6c); send(8'h08); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hac); send(8'hed); send(8'h09); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h4b); send(8'h45); send(8'h0b); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'h6b); send(8'hc5); send(8'h0d); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h5b); send(8'h45); send(8'h0e); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h8b); send(8'h4d); send(8'h0f); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h4b); send(8'hed); send(8'h0f); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'hbc); send(8'he5); send(8'h10); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h40); send(8'hfc); send(8'h85); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'hc0); send(8'h3a); send(8'hed); send(8'h11); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h1c); send(8'h46); send(8'h12); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h80); send(8'h9b); send(8'hed); send(8'h13); send(8'ha0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h20); send(8'hc0); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h08); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h10); send(8'h00); send(8'he0); send(8'h89); send(8'hd4); send(8'h20); send(8'h9d); end
      begin
        recv(b); if (b !== 8'heb) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 0: got %h expected eb", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 2: got %h expected 00", b); end
        recv(b); if (b !== 8'h89) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 3: got %h expected 89", b); end
        recv(b); if (b !== 8'hd4) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 4: got %h expected d4", b); end
        recv(b); if (b !== 8'h20) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 5: got %h expected 20", b); end
        recv(b); if (b !== 8'h9d) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 6: got %h expected 9d", b); end
        recv(b); if (b !== 8'h1a) begin bad = bad + 1; if (bad < 8) $display("upload slot 0 byte 7: got %h expected 1a", b); end
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); send(8'h00); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h22) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 22", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 3d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'hf0); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h7f) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 7f", b); end
        recv(b); if (b !== 8'h0a) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 0a", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h0a); send(8'h0a); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h06); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h09) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 09", b); end
        recv(b); if (b !== 8'ha8) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected a8", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h14); send(8'h40); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h1d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 1d", b); end
        recv(b); if (b !== 8'h17) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 17", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h7f); send(8'h7f); send(8'h7f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h0f); send(8'h40); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hfc) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected fc", b); end
        recv(b); if (b !== 8'h04) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 04", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h17); send(8'h3e); send(8'h39); send(8'h39); send(8'h3d); send(8'h09); send(8'h09); send(8'h3a); send(8'h7f); send(8'h63); send(8'h7f); send(8'h1b); send(8'h0d); send(8'h10); send(8'h1f); send(8'h1a); send(8'h22); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e2", b); end
        recv(b); if (b !== 8'h53) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 53", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h0e); send(8'h0f); send(8'h15); send(8'h2b); send(8'h3e); send(8'h19); send(8'h11); send(8'h14); send(8'h1f); send(8'h0f); send(8'h13); send(8'h28); send(8'h43); send(8'h1a); send(8'h11); send(8'h0e); send(8'hbe); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h0b) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 0b", b); end
        recv(b); if (b !== 8'h26) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 26", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h2f); send(8'h28); send(8'h29); send(8'h2d); send(8'h3b); send(8'h6c); send(8'h7f); send(8'h25); send(8'h2b); send(8'h10); send(8'h11); send(8'h4b); send(8'h32); send(8'h2a); send(8'h28); send(8'h2d); send(8'h40); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h25) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 25", b); end
        recv(b); if (b !== 8'h66) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 66", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h29); send(8'h10); send(8'h0d); send(8'h0c); send(8'h0c); send(8'h0d); send(8'h12); send(8'h22); send(8'h4c); send(8'h1a); send(8'h16); send(8'h24); send(8'h1d); send(8'h20); send(8'h23); send(8'h29); send(8'hc8); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h1b) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 1b", b); end
        recv(b); if (b !== 8'hd3) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected d3", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h7b); send(8'h23); send(8'h18); send(8'h15); send(8'h15); send(8'h15); send(8'h7f); send(8'h1f); send(8'h1e); send(8'h29); send(8'h1c); send(8'h18); send(8'h18); send(8'h18); send(8'h1d); send(8'h35); send(8'h90); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 3d", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected ff", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h12); send(8'h0e); send(8'h0f); send(8'h1f); send(8'h17); send(8'h23); send(8'h3a); send(8'h1b); send(8'h11); send(8'h0e); send(8'h0f); send(8'h13); send(8'h1b); send(8'h3a); send(8'h46); send(8'h1b); send(8'hd4); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h16) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 16", b); end
        recv(b); if (b !== 8'h3d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 3d", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h08); send(8'h06); send(8'h08); send(8'h0e); send(8'h1a); send(8'h1c); send(8'h1c); send(8'h66); send(8'h38); send(8'h37); send(8'h57); send(8'h53); send(8'h46); send(8'h3b); send(8'h13); send(8'h0b); send(8'h94); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h61) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 61", b); end
        recv(b); if (b !== 8'hae) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected ae", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h1a); send(8'h30); send(8'h79); send(8'h22); send(8'h17); send(8'h20); send(8'h5b); send(8'h20); send(8'h12); send(8'h0e); send(8'h0e); send(8'h11); send(8'h17); send(8'h13); send(8'h11); send(8'h14); send(8'h25); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h11) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 11", b); end
        recv(b); if (b !== 8'h3b) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 3b", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h1b); send(8'h11); send(8'h10); send(8'h10); send(8'h11); send(8'h17); send(8'h2a); send(8'h0d); send(8'h0f); send(8'h26); send(8'h24); send(8'h17); send(8'h16); send(8'h1e); send(8'h7f); send(8'h4c); send(8'h1a); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h0d) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 0d", b); end
        recv(b); if (b !== 8'hf4) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected f4", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h1c); send(8'h14); send(8'h14); send(8'h14); send(8'h18); send(8'h23); send(8'h4f); send(8'h1d); send(8'h0f); send(8'h12); send(8'h3d); send(8'h68); send(8'h3a); send(8'h2a); send(8'h27); send(8'h27); send(8'h77); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h01) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 01", b); end
        recv(b); if (b !== 8'hb9) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected b9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h17); send(8'h0f); send(8'h0b); send(8'h0a); send(8'h0a); send(8'h0a); send(8'h0d); send(8'h2f); send(8'h2f); send(8'h28); send(8'h1d); send(8'h1a); send(8'h1a); send(8'h1c); send(8'h23); send(8'h44); send(8'hb6); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h19) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 19", b); end
        recv(b); if (b !== 8'hd1) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected d1", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h1d); send(8'h2d); send(8'h24); send(8'h1f); send(8'h70); send(8'h3d); send(8'h51); send(8'h0d); send(8'h0d); send(8'h0c); send(8'h4f); send(8'h46); send(8'h25); send(8'h1a); send(8'h18); send(8'h19); send(8'hb6); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'he0) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected e0", b); end
        recv(b); if (b !== 8'he9) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected e9", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h3d); send(8'h3e); send(8'h35); send(8'h3b); send(8'h55); send(8'h4b); send(8'h4b); send(8'h1a); send(8'h10); send(8'h0f); send(8'h0b); send(8'h0d); send(8'h14); send(8'h24); send(8'h24); send(8'h29); send(8'hac); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h03) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 03", b); end
        recv(b); if (b !== 8'h29) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 29", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h1f); send(8'h77); send(8'h29); send(8'h19); send(8'h18); send(8'h65); send(8'h23); send(8'h15); send(8'h0f); send(8'h0d); send(8'h0f); send(8'h14); send(8'h0f); send(8'h0d); send(8'h0d); send(8'h11); send(8'h06); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'hff) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected ff", b); end
        recv(b); if (b !== 8'h16) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 16", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h00); send(8'h27); send(8'h2e); send(8'h2b); send(8'h2b); send(8'h4f); send(8'h37); send(8'h31); send(8'h31); send(8'h36); send(8'h32); send(8'h2e); send(8'h2e); send(8'h32); send(8'h43); send(8'h59); send(8'h24); send(8'h49); end
      begin
        recv(b); if (b !== 8'he2) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 0: got %h expected e2", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 1: got %h expected 00", b); end
        recv(b); if (b !== 8'h53) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 2: got %h expected 53", b); end
        recv(b); if (b !== 8'h28) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 3: got %h expected 28", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 4: got %h expected 00", b); end
        recv(b); if (b !== 8'h00) begin bad = bad + 1; if (bad < 8) $display("run slot 0 byte 5: got %h expected 00", b); end
        recv(b);
        recv(b);
        recv(b);
      end
    join
    fork
      begin send(8'he1); send(8'h01); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h05); send(8'h00); end
      begin
        recv(b); if (b !== 8'he3) begin bad = bad + 1; if (bad < 8) $display("bad checksum byte 0: got %h expected e3", b); end
      end
    join
    $display("engine top: 320 runs (2 programs, uploaded at run time), 3 uploads + 1 damaged upload, 2 info, 2 refusals: %0d errors", bad);
    $display("RESULT: %s", bad == 0 ? "PASS" : "FAIL");
    $finish;
  end
  initial begin #2000000000; $display("TIMEOUT"); $finish; end
endmodule
