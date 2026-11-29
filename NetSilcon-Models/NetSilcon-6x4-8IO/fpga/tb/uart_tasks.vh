// Shared PC-side UART tasks for the testbenches (BIT clocks per bit, rx/tx/clk in scope)
task send_byte(input [7:0] b);
    integer i;
    begin
        rx = 0; repeat (BIT) @(posedge clk);
        for (i = 0; i < 8; i = i + 1) begin rx = b[i]; repeat (BIT) @(posedge clk); end
        rx = 1; repeat (BIT) @(posedge clk);
    end
endtask
task recv_byte(output [7:0] b);
    integer i;
    begin
        @(negedge tx); repeat (BIT/2) @(posedge clk);
        for (i = 0; i < 8; i = i + 1) begin repeat (BIT) @(posedge clk); b[i] = tx; end
        repeat (BIT) @(posedge clk);
    end
endtask
// inference: A5 x0..x7 -> 5A y0..y7 class latency  (r[0] .. r[10])
reg [7:0] r [0:10];
task infer(input [63:0] x);
    integer is, ir;                                   // one loop variable per fork branch
    begin
        fork
            begin send_byte(8'hA5); for (is = 0; is < 8; is = is + 1) send_byte(x[is*8 +: 8]); end
            begin for (ir = 0; ir < 11; ir = ir + 1) recv_byte(r[ir]); end
        join
    end
endtask
function [63:0] ry(input dummy);
    integer i;
    begin for (i = 0; i < 8; i = i + 1) ry[i*8 +: 8] = r[i + 1]; end
endfunction
