`timescale 1ns/1ps
// Behavioural model of a 64 Mbit SDR SDRAM, 32 bits wide (4 banks x 2,048 rows x
// 256 columns), written for this test bench from the standard SDR SDRAM command
// set. It checks the timing rules the controller must keep and it LOSES DATA
// like a real SDRAM: a written row that was not refreshed (or opened) for more
// than 32 ms (2,048 rows, the usual 15.6 us per refresh) is corrupted the next time
// it is opened: all 256 words XOR 0xDEADBEEF, counted in `lost`. Every rule break is counted in `violations`.
module sdram_model #(
    parameter real T_RCD = 15.0, T_RP = 15.0, T_RC = 60.0, T_RAS = 42.0, T_WR = 12.0,
    parameter real T_AC = 6.0, T_OH = 2.5, T_RETAIN = 32_000_000.0   // 32 ms in ns
) (
    input  wire        clk,
    input  wire        cke, cs_n, ras_n, cas_n, we_n,
    input  wire [1:0]  ba,
    input  wire [10:0] addr,
    input  wire [3:0]  dqm,
    inout  wire [31:0] dq
);
    reg [31:0] mem [0:(1<<21)-1];
    reg [31:0] dq_drv = 32'd0; reg dq_en = 1'b0;
    assign dq = dq_en ? dq_drv : 32'hzzzz_zzzz;

    integer violations = 0, reads = 0, writes = 0, refreshes = 0, lost = 0, cl = 0, bl = 0;
    reg     mode_set = 1'b0;
    reg        active [0:3]; reg [10:0] orow [0:3];
    realtime t_act [0:3], t_pre [0:3], t_ref, last_ref [0:8191];   // per {bank, row}
    reg     written [0:8191];
    integer rr = 0, i;
    initial begin
        for (i = 0; i < 4; i = i + 1) begin active[i] = 0; t_act[i] = -1000; t_pre[i] = -1000; end
        for (i = 0; i < 8192; i = i + 1) begin last_ref[i] = 0; written[i] = 0; end
        t_ref = -1000;
    end
    task viol(input [8*48-1:0] what); begin
        violations = violations + 1;
        if (violations <= 10) $display("SDRAM model: %0s at %0t ns", what, $realtime);
    end endtask

    // burst bookkeeping
    integer edge_n = 0;
    integer rd_edge = -100, wr_left = 0; reg [1:0] bb; reg [10:0] brow; reg [7:0] bcol;
    integer w;

    always @(posedge clk) begin
        edge_n = edge_n + 1;
        // ---- data in for an ongoing write burst (word 0 comes with the command)
        if (wr_left > 0) begin
            mem[{brow, bb, bcol}] = dq; writes = writes + 1;
            bcol = bcol + 8'd1; wr_left = wr_left - 1;
            if (wr_left == 0) begin active[bb] = 0; t_pre[bb] = $realtime + T_WR; end
        end
        // ---- data out for an ongoing read burst
        if (rd_edge >= 0 && edge_n >= rd_edge + cl && edge_n < rd_edge + cl + 8) begin
            dq_drv <= #(T_AC) mem[{brow, bb, bcol}];
            dq_en  <= #(T_AC) 1'b1;
            bcol = bcol + 8'd1; reads = reads + 1;
            if (edge_n == rd_edge + cl + 7) begin active[bb] = 0; t_pre[bb] = $realtime; end
        end else if (dq_en) dq_en <= #(T_OH) 1'b0;
        // ---- command
        if (cke && !cs_n) case ({ras_n, cas_n, we_n})
            3'b011: begin                                               // ACTIVE
                if (active[ba]) viol("ACT to an open bank");
                if ($realtime - t_pre[ba] < T_RP) viol("tRP");
                if ($realtime - t_act[ba] < T_RC) viol("tRC");
                if ($realtime - t_ref < T_RC) viol("tRFC (ACT too soon after a refresh)");
                active[ba] = 1; orow[ba] = addr; t_act[ba] = $realtime;
                if (written[{ba, addr}] && $realtime - last_ref[{ba, addr}] > T_RETAIN) begin
                    for (w = 0; w < 256; w = w + 1) mem[{addr, ba, w[7:0]}] = mem[{addr, ba, w[7:0]}] ^ 32'hDEAD_BEEF;
                    lost = lost + 256;                                  // the charge has leaked away
                end
                last_ref[{ba, addr}] = $realtime;                        // opening a row refreshes it
            end
            3'b101, 3'b100: begin                                       // READ / WRITE
                if (!mode_set) viol("access before mode register");
                if (!active[ba]) viol("access to a closed bank");
                if ($realtime - t_act[ba] < T_RCD) viol("tRCD");
                if (!addr[10]) viol("no auto-precharge (not modelled)");
                if (rd_edge >= 0 && edge_n < rd_edge + cl + 8) viol("command during a read burst");
                if (wr_left > 0) viol("command during a write burst");
                bb = ba; brow = orow[ba]; bcol = addr[7:0];
                if (bcol[2:0] != 0) viol("burst not aligned to 8");
                if (cas_n == 1'b0 && we_n == 1'b0) begin                // WRITE: word 0 now
                    mem[{brow, bb, bcol}] = dq; writes = writes + 1; bcol = bcol + 8'd1; wr_left = 7;
                    written[{bb, brow}] = 1;
                end else rd_edge = edge_n;
            end
            3'b010: begin                                               // PRECHARGE
                if (addr[10]) for (i = 0; i < 4; i = i + 1) begin active[i] = 0; t_pre[i] = $realtime; end
                else begin active[ba] = 0; t_pre[ba] = $realtime; end
            end
            3'b001: begin                                               // AUTO REFRESH
                for (i = 0; i < 4; i = i + 1) if (active[i] || $realtime - t_pre[i] < T_RP) viol("refresh with a bank not idle");
                if ($realtime - t_ref < T_RC) viol("tRC between refreshes");
                t_ref = $realtime; for (i = 0; i < 4; i = i + 1) last_ref[{i[1:0], rr[10:0]}] = $realtime; rr = (rr + 1) % 2048; refreshes = refreshes + 1;
            end
            3'b000: begin                                               // LOAD MODE REGISTER
                cl = addr[6:4]; bl = 1 << addr[2:0];
                if (cl != 2 && cl != 3) viol("CAS latency not 2 or 3");
                if (bl != 8 || addr[3]) viol("this model only knows burst 8, sequential");
                mode_set = 1;
            end
            default: ;
        endcase
    end
endmodule
