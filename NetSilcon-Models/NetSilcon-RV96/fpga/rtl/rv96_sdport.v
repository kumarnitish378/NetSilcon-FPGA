// =============================================================================
// NetSilcon-RV96 : the SDRAM port. The board's built-in 8 MB SDRAM behind the
// step-1 controller (sdram/rtl/rv96_sdram.v), shared by the CPU and a copy engine.
//
// CPU registers (base 0x1300_0000):
//   +0x00..+0x1C  write: burst buffer word 0..7     read: read buffer word 0..7
//   +0x20  write: write the burst buffer to burst address value[17:0]   (32 bytes)
//   +0x24  write: read burst address value[17:0] into the read buffer
//   +0x28  write: copy source, burst address value[17:0]
//   +0x2C  write: copy {one[26], rows[25:16], first weight row[8:0]} and start it
//   +0x30  read:  {ready[1], busy[0]}   busy = a burst or a copy is running
//   +0x34  read:  clocks the copy engine waited for the SDRAM (statistics)
//
// Copy engine (weights SDRAM -> weight RAM): one weight row = 96 lanes = 96 bytes =
// 24 words = 3 bursts, stored one after the other. Word k of a row goes to weight RAM
// bank k (lanes 4k..4k+3), address row. Rows follow each other in the SDRAM.
// The weight RAM may be written while the NPU runs a tile from other rows.
// one = 1: each row is ONE burst (lanes 0..31, banks 0..7), rows are consecutive bursts;
// lanes 32..95 keep what they held (attention: the V cache, kv_dim = 32 lanes).
// =============================================================================
module rv96_sdport #(
    parameter INIT_CLOCKS = 5400,
    parameter RD_DLY = 2'd0              // board 0 (measured), simulation model 1
) (
    input  wire        clk,
    input  wire        resetn,
    // CPU
    input  wire        c_we,             // one clock per bus write
    input  wire        c_sel,            // address in this block
    input  wire [5:0]  c_addr,           // byte offset [5:0]
    input  wire [31:0] c_wdata,
    output reg  [31:0] c_rdata = 32'd0,  // registered, valid the clock after the request
    // weight RAM write port
    output reg         w_we = 1'b0,
    output reg  [4:0]  w_bank = 5'd0,
    output reg  [8:0]  w_addr = 9'd0,
    output reg  [31:0] w_wdata = 32'd0,
    // SDRAM pins
    output wire        sd_clk, sd_cke, sd_cs_n, sd_ras_n, sd_cas_n, sd_we_n,
    output wire [10:0] sd_addr,
    output wire [1:0]  sd_ba,
    output wire [3:0]  sd_dqm,
    inout  wire [31:0] sd_dq
);
    reg  [31:0] wbuf [0:7];
    reg  [31:0] rbuf [0:7];
    reg         req = 1'b0, we = 1'b0;
    reg  [17:0] baddr = 18'd0;
    wire        ready, ack, wtake, rvalid;
    wire [2:0]  wword, rcnt;
    wire [31:0] rdata, refreshes;
    rv96_sdram #(.INIT_CLOCKS(INIT_CLOCKS)) sd (.clk(clk), .resetn(resetn),
        .ready(ready), .req(req), .ack(ack), .we(we), .baddr(baddr), .rd_dly(RD_DLY),
        .wdata(wbuf[wword]), .wtake(wtake), .wword(wword),
        .rvalid(rvalid), .rdata(rdata), .rcnt(rcnt), .refreshes(refreshes),
        .sd_clk(sd_clk), .sd_cke(sd_cke), .sd_cs_n(sd_cs_n), .sd_ras_n(sd_ras_n),
        .sd_cas_n(sd_cas_n), .sd_we_n(sd_we_n), .sd_addr(sd_addr), .sd_ba(sd_ba),
        .sd_dqm(sd_dqm), .sd_dq(sd_dq));

    // ------------------------------------------------------------ state
    localparam M_IDLE = 2'd0, M_CPU = 2'd1, M_COPY = 2'd2;
    reg  [1:0]  mode = M_IDLE;
    reg         waiting = 1'b0;          // request taken, burst running
    reg  [17:0] c_src = 18'd0;           // copy: next burst address
    reg  [9:0]  c_rows = 10'd0;          // copy: rows left to request
    reg  [8:0]  c_row = 9'd0;            // copy: weight row of the burst being read
    reg  [1:0]  c_part = 2'd0;           // copy: burst 0..2 within the row
    reg  [8:0]  d_row = 9'd0;            // row of the data now arriving
    reg  [1:0]  d_part = 2'd0;
    reg         one = 1'b0;              // copy: one burst per row
    reg  [31:0] stall = 32'd0;
    wire        busy = mode != M_IDLE;
    integer k;

    always @(posedge clk) begin
        w_we <= 1'b0;
        // CPU register writes
        if (c_sel && c_we) begin
            if (!c_addr[5]) wbuf[c_addr[4:2]] <= c_wdata;
            else if (!busy) case (c_addr[4:2])
                3'd0: begin mode <= M_CPU; we <= 1'b1; baddr <= c_wdata[17:0]; req <= 1'b1; end
                3'd1: begin mode <= M_CPU; we <= 1'b0; baddr <= c_wdata[17:0]; req <= 1'b1; end
                3'd2: c_src <= c_wdata[17:0];
                3'd3: if (c_wdata[25:16] != 10'd0) begin
                          mode <= M_COPY; we <= 1'b0; c_row <= c_wdata[8:0]; c_rows <= c_wdata[25:16]; one <= c_wdata[26];
                          c_part <= 2'd0; baddr <= c_src; req <= 1'b1;
                          d_row <= c_wdata[8:0]; d_part <= 2'd0;
                      end
                default: ;
            endcase
        end
        if (c_sel) c_rdata <= !c_addr[5] ? rbuf[c_addr[4:2]] :
                              c_addr[4:2] == 3'd4 ? {30'd0, ready, busy} :
                              c_addr[4:2] == 3'd5 ? stall : 32'd0;

        // one burst at a time: hold req until ack, then wait for ready
        if (ack) begin req <= 1'b0; waiting <= 1'b1; end
        if (mode == M_COPY && (req || waiting)) stall <= stall + 32'd1;

        // read data
        if (rvalid && mode == M_CPU) rbuf[rcnt] <= rdata;
        if (rvalid && mode == M_COPY) begin
            w_we <= 1'b1; w_bank <= {d_part, rcnt} ; w_addr <= d_row; w_wdata <= rdata;
        end

        // burst finished
        if (waiting && ready && !ack) begin
            waiting <= 1'b0;
            if (mode == M_CPU) mode <= M_IDLE;
            else begin                                   // copy: next burst or done
                if (d_part == 2'd2 || one) begin d_part <= 2'd0; d_row <= d_row + 9'd1; end
                else d_part <= d_part + 2'd1;
                if ((c_part == 2'd2 || one) && c_rows == 10'd1) mode <= M_IDLE;
                else begin
                    if (c_part == 2'd2 || one) begin c_part <= 2'd0; c_rows <= c_rows - 10'd1; c_row <= c_row + 9'd1; end
                    else c_part <= c_part + 2'd1;
                    baddr <= baddr + 18'd1; req <= 1'b1;
                end
            end
        end
        if (!resetn) begin mode <= M_IDLE; req <= 1'b0; waiting <= 1'b0; end
    end
    // bank = {d_part, rcnt}: d_part 0..2 -> banks 0..7, 8..15, 16..23
endmodule
