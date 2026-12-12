`timescale 1ns/1ps
// Full system: PicoRV32 running the real firmware + NPU + UART. The testbench is the PC:
// it sends each command over the serial line (fast baud for simulation, with a gap after
// every byte so the firmware sees bytes no faster than on the board), waits for the reply
// bytes, and writes everything it receives to soc_rx.txt for check_soc.py.
module tb_soc;
    `include "soc_n.vh"
    parameter CPB = 16;            // clocks per bit in simulation (board: 234)
    parameter GAP = 300;           // idle clocks after each byte: period 460 clocks, 5x faster than the board (2340)
    reg clk = 0; always #18.518 clk = ~clk;      // 27 MHz: the SDRAM model checks real time
    reg resetn = 0;
    reg rx = 1; wire tx; wire [5:0] leds; wire busy;
    wire sclk, cke, cs_n, ras_n, cas_n, we_n; wire [10:0] a; wire [1:0] ba; wire [3:0] dqm; wire [31:0] dq;
    rv96_soc #(.CLKS_PER_BIT(CPB), .FW("../fw/fw"), .SD_RD_DLY(2'd1)) dut (.clk(clk), .resetn(resetn),
        .uart_rx(rx), .uart_tx(tx), .leds(leds), .npu_busy(busy),
        .sd_clk(sclk), .sd_cke(cke), .sd_cs_n(cs_n), .sd_ras_n(ras_n), .sd_cas_n(cas_n), .sd_we_n(we_n),
        .sd_addr(a), .sd_ba(ba), .sd_dqm(dqm), .sd_dq(dq));
    sdram_model m (.clk(sclk), .cke(cke), .cs_n(cs_n), .ras_n(ras_n), .cas_n(cas_n), .we_n(we_n),
        .ba(ba), .addr(a), .dqm(dqm), .dq(dq));

    reg [7:0]  txm [0:N_TX-1];
    reg [47:0] seg [0:N_SEG-1];
    integer f, s, i, p = 0, nrx = 0, want, tmo, k;
    integer busy_clk = 0;
    always @(posedge clk) if (busy) busy_clk = busy_clk + 1;
    integer fifo_max = 0;                       // most bytes ever waiting in the receive FIFO
    always @(posedge clk) if (dut.f_n > fifo_max) fifo_max = dut.f_n;

    task send(input [7:0] b);
        integer n;
        begin
            rx = 0; repeat (CPB) @(posedge clk);
            for (n = 0; n < 8; n = n + 1) begin rx = b[n]; repeat (CPB) @(posedge clk); end
            rx = 1; repeat (CPB + GAP) @(posedge clk);
        end
    endtask

    // receiver: sample in the middle of each bit
    reg [7:0] rb; integer rn;
    always begin
        @(negedge tx);
        repeat (CPB / 2) @(posedge clk);
        for (rn = 0; rn < 8; rn = rn + 1) begin repeat (CPB) @(posedge clk); rb[rn] = tx; end
        repeat (CPB) @(posedge clk);
        $fwrite(f, "%02x\n", rb); nrx = nrx + 1;
    end

    initial begin
        $readmemh("soc_tx.mem", txm); $readmemh("soc_seg.mem", seg);
        f = $fopen("soc_rx.txt", "w");
        repeat (20) @(posedge clk); resetn = 1;
        repeat (2000) @(posedge clk);
        for (s = 0; s < N_SEG; s = s + 1) begin
            want = nrx + seg[s][23:0];
            for (i = 0; i < seg[s][47:24]; i = i + 1) begin send(txm[p]); p = p + 1; end
            tmo = 0;
            while (nrx < want && tmo < 400000000) begin @(posedge clk); tmo = tmo + 1; end
            if (nrx < want) begin $display("command %0d: reply timeout (%0d of %0d bytes)", s, nrx, want); s = N_SEG; end
            $fwrite(f, "#\n");
            if (dut.overruns != 0 && s < 12) $display("command %0d: %0d receive overruns so far", s, dut.overruns);
            if (s % 10 == 0) $display("command %0d of %0d done at %0t", s, N_SEG, $time);
        end
        repeat (2000) @(posedge clk);
        $display("sent %0d bytes, received %0d, NPU busy %0d clocks, receive FIFO peak %0d of 64 bytes, overruns %0d", p, nrx, busy_clk, fifo_max, dut.overruns);
        $display("SDRAM model: %0d writes, %0d reads, %0d refreshes, %0d words lost, %0d timing violations",
                 m.writes, m.reads, m.refreshes, m.lost, m.violations);
        $fclose(f); $finish;
    end
endmodule
