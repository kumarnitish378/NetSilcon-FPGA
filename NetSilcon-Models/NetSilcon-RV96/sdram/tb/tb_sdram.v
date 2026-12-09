`timescale 1ns/1ps
// SDRAM step 1 test bench: the board top (controller + test engine + UART) against the
// SDRAM model, driven over the serial line like the PC does. 27 MHz clock.
//   1. 'Q'  -> init done
//   2. 'T' seed 0x00000000, 4,096 bursts (128 KB)
//   3. 'T' seed 0xA5A5A5A5, 262,144 bursts (all 8 MB): takes about 330 ms of chip time,
//      so rows must be refreshed or the model corrupts them
//   4. 'T' seed 0xFFFFFFFF, 1,000 bursts
// Each test must report 0 errors, and the model must see 0 rule violations.
module tb_sdram;
    parameter CPB = 8;
    reg clk = 0; always #18.518 clk = ~clk;
    reg rx = 1; wire tx; wire [5:0] leds;
    wire sclk, cke, cs_n, cas_n, ras_n, we_n; wire [31:0] dq; wire [10:0] a; wire [1:0] ba; wire [3:0] dqm;
    tangnano20k_sdram #(.CLKS_PER_BIT(CPB), .INIT_CLOCKS(5400)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .leds(leds),
        .O_sdram_clk(sclk), .O_sdram_cke(cke), .O_sdram_cs_n(cs_n), .O_sdram_cas_n(cas_n), .O_sdram_ras_n(ras_n),
        .O_sdram_wen_n(we_n), .IO_sdram_dq(dq), .O_sdram_addr(a), .O_sdram_ba(ba), .O_sdram_dqm(dqm));
    sdram_model m (.clk(sclk), .cke(cke), .cs_n(cs_n), .ras_n(ras_n), .cas_n(cas_n), .we_n(we_n),
        .ba(ba), .addr(a), .dqm(dqm), .dq(dq));

    task send(input [7:0] b); integer n; begin
        rx = 0; repeat (CPB) @(posedge clk);
        for (n = 0; n < 8; n = n + 1) begin rx = b[n]; repeat (CPB) @(posedge clk); end
        rx = 1; repeat (CPB * 2) @(posedge clk);
    end endtask
    reg [7:0] rb [0:63]; integer nrx = 0;
    reg [7:0] r; integer rn;
    always begin
        @(negedge tx); repeat (CPB / 2) @(posedge clk);
        for (rn = 0; rn < 8; rn = rn + 1) begin repeat (CPB) @(posedge clk); r[rn] = tx; end
        repeat (CPB) @(posedge clk);
        rb[nrx] = r; nrx = nrx + 1;
    end
    function [31:0] w32(input integer o); w32 = {rb[o+3], rb[o+2], rb[o+1], rb[o]}; endfunction

    integer fails = 0, k, c;
    task run_test(input [31:0] seed, input [23:0] n); begin
        nrx = 0;
        send("T"); for (k = 0; k < 4; k = k + 1) send(seed[8*k +: 8]); for (k = 0; k < 3; k = k + 1) send(n[8*k +: 8]);
        wait (nrx == 30);
        c = 0; for (k = 1; k < 29; k = k + 1) c = c + rb[k];
        $display("test seed %08x, %0d bursts (%0d KB): errors %0d, first error at word %08x (expected %08x, got %08x), fill %0d clocks, check %0d clocks, refreshes %0d, checksum %s",
                 seed, n, n / 32, w32(1), w32(5), w32(9), w32(13), w32(17), w32(21), w32(25), (c & 255) == rb[29] ? "ok" : "BAD");
        $display("   = %0.1f MB/s write, %0.1f MB/s read at 27 MHz", n * 32.0 / (w32(17) / 27.0), n * 32.0 / (w32(21) / 27.0));
        if (rb[0] != "T" || w32(1) != 0 || w32(5) != 32'hFFFF_FFFF || (c & 255) != rb[29]) fails = fails + 1;
    end endtask

    task set_dly(input [1:0] d); begin
        nrx = 0; send("D"); send({6'd0, d}); wait (nrx == 3);
        if (rb[0] != "d" || rb[1] != d || rb[2] != d) fails = fails + 1;
    end endtask
    // capture-delay sweep: only d = 1 may be error-free in the model
    task sweep_dly; integer d; begin
        for (d = 0; d < 4; d = d + 1) begin
            set_dly(d); nrx = 0;
            send("T"); for (k = 0; k < 4; k = k + 1) send(8'h00); send(8'd64); send(8'd0); send(8'd0);
            wait (nrx == 30);
            $display("read delay %0d: errors %0d of 512 words, first at word %08x expected %08x got %08x", d, w32(1), w32(5), w32(9), w32(13));
            if ((d == 1) != (w32(1) == 0)) fails = fails + 1;
        end
        set_dly(1);
    end endtask

    initial begin
        repeat (6000) @(posedge clk);
        send("Q"); wait (nrx == 7);
        $display("info: SDRAM ready %0d, refreshes so far %0d", rb[1], w32(2));
        if (rb[0] != "q" || rb[1] != 1) fails = fails + 1;
        sweep_dly;                       // ends with the model's delay 1 set
        run_test(32'h0000_0000, 24'd4096);
        run_test(32'hA5A5_A5A5, 24'd262144);
        run_test(32'hFFFF_FFFF, 24'd1000);
        $display("SDRAM model: %0d writes, %0d reads, %0d refreshes, %0d words lost to missing refresh, %0d timing violations",
                 m.writes, m.reads, m.refreshes, m.lost, m.violations);
        if (m.violations || m.lost) fails = fails + 1;
        if (fails == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
        $finish;
    end
endmodule
