// tb_lgn_uart.v -- the UART top with all 4 circuits against the Python golden vectors.
`timescale 1ns/1ps
module tb_lgn_uart;
    localparam CPB = 8, N = 300;
    reg clk = 0; always #18.5 clk = ~clk;
    reg rx = 1; wire tx; wire [5:0] leds;
    tangnano20k_lgn #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .leds(leds));
    reg [39:0] g [0:4*4096-1];
    initial begin
        $readmemh("../exp01_w180/golden.hex",  g, 0, 4095);
        $readmemh("../exp01_w360/golden.hex",  g, 4096, 8191);
        $readmemh("../exp01_w720/golden.hex",  g, 8192, 12287);
        $readmemh("../exp01_w1440/golden.hex", g, 12288, 16383);
    end
    task send(input [7:0] b); integer i; begin
        rx = 0; repeat (CPB) @(posedge clk);
        for (i = 0; i < 8; i = i + 1) begin rx = b[i]; repeat (CPB) @(posedge clk); end
        rx = 1; repeat (CPB) @(posedge clk);
    end endtask
    task recv(output [7:0] b); integer i; begin
        @(negedge tx); repeat (CPB / 2) @(posedge clk);
        for (i = 0; i < 8; i = i + 1) begin repeat (CPB) @(posedge clk); b[i] = tx; end
        repeat (CPB) @(posedge clk);
    end endtask
    integer m, k, bad = 0, cnt = 0; reg [7:0] a, s, o; reg [39:0] v;
    initial begin
        repeat (20) @(posedge clk);
        send(8'hA6); recv(a); recv(s); recv(o);
        if ({a, s, o} !== 24'h5AFF04) begin bad = bad + 1; $display("info reply %h %h %h", a, s, o); end
        for (m = 0; m < 4; m = m + 1)
            for (k = 0; k < N; k = k + 1) begin
                v = g[m * 4096 + (k * 13) % 4096];          // spread over the whole file
                send(8'hA5); send(m); send(v[39:32]); send(v[31:24]); send(v[23:16]);
                fork send(v[15:8]); begin recv(a); recv(s); recv(o); end join
                cnt = cnt + 1;
                if (a !== 8'h5A || s !== m || o[4:3] !== v[5:4] || o[2:0] !== v[2:0]) begin
                    bad = bad + 1;
                    if (bad < 10) $display("MISMATCH core %0d vec %0d: got %h %h %h want speed %0d steer %0d", m, k, a, s, o, v[5:4], v[2:0]);
                end
            end
        $display("UART top: %0d requests on 4 circuits + info, %0d mismatches", cnt, bad);
        $display("RESULT: %s", bad == 0 ? "PASS" : "FAIL");
        $finish;
    end
endmodule
