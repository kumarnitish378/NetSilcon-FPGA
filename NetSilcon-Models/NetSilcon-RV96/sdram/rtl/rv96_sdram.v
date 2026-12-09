// =============================================================================
// NetSilcon-RV96 SDRAM step 1: a controller for the GW2AR-18's built-in SDRAM
//
// The Tang Nano 20K's FPGA package holds a 64 Mbit SDR SDRAM, 32 bits wide:
// 4 banks x 2,048 rows x 256 columns x 32 bits = 8 MB. It is reached through the
// top-level ports O_sdram_* / IO_sdram_dq (no pin constraints needed).
//
// This controller works in bursts of 8 words (32 bytes). Every burst opens its
// row, reads or writes 8 words with auto-precharge, and closes it again, so the
// user never handles rows. Auto-refresh runs by itself every 384 clocks
// (the SDRAM needs 4,096 refreshes per 64 ms, one per 15.6 us = 421 clocks).
//
// Clock: everything runs on one clock (27 MHz on the board); the SDRAM gets the
// inverted clock, so it samples commands and write data in the middle of our
// cycle. With CAS latency 2 a read word arrives 3 of our clocks after the READ
// command (see the timing note at the read capture).
//
// Word address a[20:0] -> row a[20:10], column {a[9:5], a[2:0]}, bank a[4:3]:
// a burst is 8 consecutive words of one row, and consecutive bursts go to the
// 4 banks in turn (ready for overlapping bursts later).
//
// User side:
//   hold req + we + baddr (burst address = word address / 8) until ack; ready
//   comes back when the burst is finished. A refresh may come first. For a write,
//   while wtake is high the controller takes wdata for word wword at the next
//   clock edge (wdata may be combinational from wword); for a read, rvalid
//   pulses once per word with rdata and its index rcnt.
// =============================================================================
module rv96_sdram #(
    parameter INIT_CLOCKS = 5400,     // 200 us at 27 MHz before the first command
    parameter REFRESH_EVERY = 384     // clocks between auto-refreshes (< 421)
) (
    input  wire        clk,
    input  wire        resetn,
    // user side
    output reg         ready = 1'b0,  // init done and idle
    input  wire        req,
    output reg         ack = 1'b0,    // one clock: the request was taken
    input  wire        we,
    input  wire [17:0] baddr,
    input  wire [1:0]  rd_dly,        // read capture delay: first word taken RD_W0-2+rd_dly clocks into S_READ (board 0, simulation model 1)
    input  wire [31:0] wdata,
    output wire        wtake,         // wdata for word wword is taken at the next edge
    output wire [2:0]  wword,
    output reg         rvalid = 1'b0,
    output reg  [31:0] rdata = 32'd0,
    output reg  [2:0]  rcnt = 3'd0,
    output reg  [31:0] refreshes = 32'd0,
    // SDRAM side
    output wire        sd_clk,
    output wire        sd_cke,
    output wire        sd_cs_n,
    output reg         sd_ras_n = 1'b1,
    output reg         sd_cas_n = 1'b1,
    output reg         sd_we_n  = 1'b1,
    output reg  [10:0] sd_addr  = 11'd0,
    output reg  [1:0]  sd_ba    = 2'd0,
    output wire [3:0]  sd_dqm,
    inout  wire [31:0] sd_dq
);
    assign sd_clk  = ~clk;
    assign sd_cke  = 1'b1;
    assign sd_cs_n = 1'b0;
    assign sd_dqm  = 4'b0000;

    reg        dq_oe = 1'b0;
    reg [31:0] dq_out = 32'd0;
    assign sd_dq = dq_oe ? dq_out : 32'hzzzz_zzzz;

    // commands {ras, cas, we}
    localparam C_NOP = 3'b111, C_ACT = 3'b011, C_RD = 3'b101, C_WR = 3'b100,
               C_PRE = 3'b010, C_REF = 3'b001, C_MRS = 3'b000;
    // mode register: burst length 8, sequential, CAS latency 2, burst write
    localparam [10:0] MODE = {1'b0, 3'b000, 3'b010, 1'b0, 3'b011};

    localparam S_WAIT = 3'd0, S_INIT = 3'd1, S_IDLE = 3'd2, S_WRITE = 3'd3, S_READ = 3'd4, S_REF = 3'd5;
    reg [2:0]  st = S_WAIT;
    reg [15:0] cyc = 16'd0;
    reg [15:0] rcount = 16'd0;       // clocks since the last refresh
    reg [17:0] b = 18'd0;

    task cmd(input [2:0] c); begin {sd_ras_n, sd_cas_n, sd_we_n} <= c; end endtask

    // read capture: the READ command is on the pins during our clock k; the SDRAM
    // samples it at the falling edge in the middle of k; with CAS latency 2 word 0
    // is valid from about 2.5 clocks later until 3.5 clocks later; our rising edge
    // at k + 3 samples it in the middle of that window. So word i is captured at
    // the edge that starts clock k + 3 + i.
    localparam RD_CMD = 16'd1;       // the READ command is on the pins in clock 1 (clock 0 = ACT)
    localparam RD_W0  = RD_CMD + 16'd3;
    wire [15:0] rd_first = RD_W0 - 16'd2 + {14'd0, rd_dly};
    assign wtake = st == S_WRITE && cyc <= 16'd7;
    assign wword = cyc[2:0];

    always @(posedge clk) begin
        cmd(C_NOP);
        rvalid <= 1'b0; ack <= 1'b0;
        rcount <= rcount + 16'd1;
        if (!resetn) begin
            st <= S_WAIT; cyc <= 0; ready <= 1'b0; dq_oe <= 1'b0; rcount <= 0;
        end else case (st)
        S_WAIT: begin                                   // power-up wait
            cyc <= cyc + 16'd1;
            if (cyc == INIT_CLOCKS) begin st <= S_INIT; cyc <= 0; end
        end
        S_INIT: begin                                   // precharge all, 2 refreshes, mode register
            cyc <= cyc + 16'd1;
            case (cyc)
                16'd0:  begin cmd(C_PRE); sd_addr <= 11'h400; end   // A10 = all banks
                16'd2:  cmd(C_REF);
                16'd7:  cmd(C_REF);
                16'd12: begin cmd(C_MRS); sd_addr <= MODE; sd_ba <= 2'b00; end
                16'd15: begin st <= S_IDLE; ready <= 1'b1; rcount <= 0; end
                default: ;
            endcase
        end
        S_IDLE: begin
            cyc <= 0;
            if (rcount >= REFRESH_EVERY) begin
                st <= S_REF; ready <= 1'b0; cmd(C_REF); rcount <= 0; refreshes <= refreshes + 32'd1;
            end else if (req) begin
                ready <= 1'b0; b <= baddr; ack <= 1'b1;
                cmd(C_ACT); sd_ba <= baddr[1:0]; sd_addr <= baddr[17:7];   // bank a[4:3], row a[20:10]
                st <= we ? S_WRITE : S_READ;
            end
        end
        S_REF: begin                                    // tRC 60 ns: wait 3 clocks
            cyc <= cyc + 16'd1;
            if (cyc == 16'd3) begin st <= S_IDLE; ready <= 1'b1; end
        end
        S_WRITE: begin
            // clock 0 was ACT (tRCD 15 ns < 1 clock). Clocks 1..8: WRITE + 8 data words.
            cyc <= cyc + 16'd1;
            if (cyc <= 16'd7) begin
                dq_oe <= 1'b1; dq_out <= wdata;
                if (cyc == 16'd0) begin
                    cmd(C_WR); sd_ba <= b[1:0];
                    sd_addr <= {1'b1, 2'b00, b[6:2], 3'b000};  // A10 = auto-precharge, A7..A0 = column a[7:3],000
                end
            end else dq_oe <= 1'b0;
            // write recovery 2 clocks + precharge 2 clocks after the last word
            if (cyc == 16'd12) begin st <= S_IDLE; ready <= 1'b1; end
        end
        S_READ: begin
            cyc <= cyc + 16'd1;
            if (cyc == 16'd0) begin
                cmd(C_RD); sd_ba <= b[1:0]; sd_addr <= {1'b1, 2'b00, b[6:2], 3'b000};
            end
            if (cyc >= rd_first && cyc <= rd_first + 16'd7) begin
                rvalid <= 1'b1; rdata <= sd_dq; rcnt <= cyc[2:0] - rd_first[2:0];
            end
            if (cyc == rd_first + 16'd9) begin st <= S_IDLE; ready <= 1'b1; end
        end
        default: st <= S_WAIT;
        endcase
    end
endmodule
