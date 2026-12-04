// =============================================================================
// NetSilcon-NF4x4 : the neuron fabric. 16 neuron blocks + routing + wave controller
//
//   Configuration (per block: en, wave, nsrc, relu, shift, 8 source ids; global: output
//   map, number of waves) and weights live in TWO banks. The loader writes the bank that
//   is not running; `swap` makes it active (and clears the block states). So a new
//   ARCHITECTURE and a new MODEL arrive together, at run time, without a new bitstream.
//
//   Inference: inputs x0..x15 -> input groups 16..19 (written into every block's
//   source-group RAM, 4 clocks). For wave w = 0 .. n_waves-1: start every enabled block
//   of wave w at the same time, wait until all are done, then COMMIT their outputs
//   together (one block per clock into every block's source-group RAM). Blocks read the committed values, so a block that
//   reads a block of the same or a later wave gets its previous value (recurrence).
//   Block outputs keep their values between inferences until `clear` or `swap`.
//   Maths identical to python/model/nf44.py (bit-exact).
// =============================================================================
module nf_fabric (
    input  wire         clk,
    input  wire         start,            // 1-clock pulse, x_in valid (held until the run starts)
    input  wire [127:0] x_in,             // 16 inputs, x0 in bits 7:0
    output reg          busy = 1'b0,
    output reg          done = 1'b0,      // 1-clock pulse, y_out valid
    output reg  [127:0] y_out = 128'd0,
    output reg  [15:0]  latency = 16'd0,  // clocks from start to done
    input  wire         clear,            // clear all block states (idle only)
    // configuration / weight write port (loader), writes the inactive bank
    input  wire         cfg_we,
    input  wire [3:0]   cfg_k,
    input  wire [63:0]  cfg_d,
    input  wire         glob_we,
    input  wire [31:0]  glob_d,
    input  wire         w_we,
    input  wire [3:0]   w_k,
    input  wire [5:0]   w_word,
    input  wire [31:0]  w_d,
    input  wire         swap,             // 1-clock pulse: make the written bank active (idle only)
    output reg          bank = 1'b0
);
    // ------------------------------------------------------------ configuration banks
    // registers, not block RAM: 16 blocks read cfg at the same time (Gowin would copy a BSRAM per read port)
    (* syn_ramstyle = "registers" *) reg [63:0] cfg  [0:31] /* synthesis syn_ramstyle = "registers" */;   // {bank, k}
    (* syn_ramstyle = "registers" *) reg [31:0] glob [0:1] /* synthesis syn_ramstyle = "registers" */;
    integer ii, i0, i1;
    initial begin
        for (i0 = 0; i0 < 32; i0 = i0 + 1) cfg[i0] = 64'd0;
        glob[0] = 32'h0000_7FFF; glob[1] = 32'h0000_7FFF;
        `include "nf_builtin_cfg.vh"      // built-in model in bank 0
    end
    always @(posedge clk) begin
        if (cfg_we)  cfg[{~bank, cfg_k}] <= cfg_d;
        if (glob_we) glob[~bank] <= glob_d;
    end
    wire [31:0] g = glob[bank];
    wire [2:0]  n_waves_m1 = g[22:20];

    // ------------------------------------------------------------ state + source-group RAM writes
    (* syn_ramstyle = "registers" *) reg [31:0] S [0:15] /* synthesis syn_ramstyle = "registers" */;   // committed block outputs (also drive y_out)
    reg  [127:0] xg = 128'd0;
    initial for (i1 = 0; i1 < 16; i1 = i1 + 1) S[i1] = 32'd0;
    reg          aw_we = 1'b0;
    reg  [4:0]   aw_addr = 5'd0;
    reg  [31:0]  aw_data = 32'd0;
    genvar k;

    // ------------------------------------------------------------ 16 neuron blocks
    reg  [2:0]  w = 3'd0;
    reg         launch = 1'b0;
    wire [15:0] b_busy, b_done, in_wave;
    wire [1535:0] b_acc;                  // 16 blocks x 4 lanes x 24 bit
    wire [15:0] b_relu;
    wire [79:0] b_shift;
    generate for (k = 0; k < 16; k = k + 1) begin : blk
        localparam [7:0] D1 = 48 + k / 10, D0 = 48 + k % 10;
        wire [63:0] c = cfg[{bank, k[3:0]}];
        assign in_wave[k] = c[0] && (c[3:1] == w);
        assign b_relu[k] = c[7];
        assign b_shift[k*5 +: 5] = c[12:8];
        nf_block #(.INIT({"wmem_", D1, D0, ".mem"})) u (.clk(clk), .start(launch && in_wave[k]), .bank(bank),
                    .nsrc_m1(c[6:4]), .src(c[52:13]),
                    .aw_we(aw_we), .aw_addr(aw_addr), .aw_data(aw_data),
                    .busy(b_busy[k]), .done(b_done[k]), .acc_out(b_acc[k*96 +: 96]),
                    .we(w_we && w_k == k), .waddr({~bank, w_word}), .wdata(w_d));
    end endgenerate

    // ------------------------------------------------------------ wave controller
    localparam C_IDLE = 4'd0, C_LAUNCH = 4'd1, C_GAP = 4'd2, C_WAIT = 4'd3, C_COMMIT = 4'd4, C_OUT = 4'd5,
               C_XIN = 4'd6, C_WR = 4'd7, C_ZERO = 4'd8;
    reg [3:0]  st = C_IDLE;
    reg [4:0]  zc = 5'd0;                 // RAM write counter (input groups / zeroing)
    reg [15:0] pend = 16'd0;              // blocks of this wave still to requantize + write
    wire [3:0] nxt;                       // lowest pending block
    assign nxt = pend[0] ? 4'd0 : pend[1] ? 4'd1 : pend[2] ? 4'd2 : pend[3] ? 4'd3 :
                 pend[4] ? 4'd4 : pend[5] ? 4'd5 : pend[6] ? 4'd6 : pend[7] ? 4'd7 :
                 pend[8] ? 4'd8 : pend[9] ? 4'd9 : pend[10] ? 4'd10 : pend[11] ? 4'd11 :
                 pend[12] ? 4'd12 : pend[13] ? 4'd13 : pend[14] ? 4'd14 : 4'd15;
    // ---- ONE shared requantizer (issue: block nxt, lane ql; result 2 clocks later)
    reg  [1:0]  ql = 2'd0;
    wire        issue = (st == C_WR) && (pend != 16'd0);
    reg         v1 = 1'b0, v2 = 1'b0;
    reg  [3:0]  k1 = 4'd0, k2 = 4'd0;
    reg  [1:0]  l1 = 2'd0, l2 = 2'd0;
    reg  [31:0] asm = 32'd0;
    wire [95:0] acc_k = b_acc[nxt*96 +: 96];
    wire [7:0]  yq;
    nf_requant u_rq (.clk(clk), .acc_in(acc_k[ql*24 +: 24]), .s(b_shift[nxt*5 +: 5]), .relu(b_relu[nxt]), .y(yq));
    always @(posedge clk) begin
        v1 <= issue; k1 <= nxt; l1 <= ql;
        v2 <= v1;    k2 <= k1;  l2 <= l1;
    end

    // requests that arrive while the controller is not idle (e.g. start during the
    // 16-clock zeroing after a swap) are kept and served in C_IDLE
    reg p_start = 1'b0, p_swap = 1'b0, p_clear = 1'b0;
    always @(posedge clk) begin
        done <= 1'b0; launch <= 1'b0; aw_we <= 1'b0;
        if (busy) latency <= latency + 16'd1;
        if (start) p_start <= 1'b1;
        if (swap)  p_swap  <= 1'b1;
        if (clear) p_clear <= 1'b1;
        case (st)
            C_IDLE: begin
                if (p_swap || swap) begin
                    p_swap <= 1'b0; p_clear <= 1'b0;
                    bank <= ~bank; zc <= 5'd0; st <= C_ZERO;
                    for (ii = 0; ii < 16; ii = ii + 1) S[ii] <= 32'd0;
                end else if (p_clear || clear) begin
                    p_clear <= 1'b0; zc <= 5'd0; st <= C_ZERO;
                    for (ii = 0; ii < 16; ii = ii + 1) S[ii] <= 32'd0;
                end else if (p_start || start) begin
                    p_start <= 1'b0;
                    busy <= 1'b1; latency <= 16'd1; xg <= x_in; w <= 3'd0; zc <= 5'd0; st <= C_XIN;
                end
            end
            C_ZERO: begin                                 // zero the block entries 0..15 of every copy
                aw_we <= 1'b1; aw_addr <= zc; aw_data <= 32'd0; zc <= zc + 5'd1;
                if (zc == 5'd15) st <= C_IDLE;
            end
            C_XIN: begin                                  // input groups -> words 16..19
                aw_we <= 1'b1; aw_addr <= 5'd16 + zc; aw_data <= xg[zc[1:0]*32 +: 32]; zc <= zc + 5'd1;
                if (zc == 5'd3) st <= C_LAUNCH;
            end
            C_LAUNCH: begin launch <= 1'b1; st <= C_GAP; end
            C_GAP:    st <= C_WAIT;                       // blocks raise busy now
            C_WAIT:   if (b_busy == 16'd0) st <= C_COMMIT;
            C_COMMIT: begin pend <= in_wave; ql <= 2'd0; st <= C_WR; end
            C_WR: begin                                   // feed the shared requantizer, 1 sum per clock
                if (pend != 16'd0) begin
                    ql <= ql + 2'd1;
                    if (ql == 2'd3) pend[nxt] <= 1'b0;
                end else if (!v1 && !v2) begin            // pipeline empty: wave committed
                    if (w == n_waves_m1) st <= C_OUT;
                    else begin w <= w + 3'd1; st <= C_LAUNCH; end
                end
            end
            default: ;
        endcase
        // ---- shared requantizer output: assemble 4 lanes, then write S + every RAM copy
        if (v2) begin
            asm <= {yq, asm[31:8]};
            if (l2 == 2'd3) begin
                S[k2] <= {yq, asm[31:8]};
                aw_we <= 1'b1; aw_addr <= {1'b0, k2}; aw_data <= {yq, asm[31:8]};
            end
        end
        case (st)
            C_OUT: begin
                y_out <= {sel_out(g[19:15]), sel_out(g[14:10]), sel_out(g[9:5]), sel_out(g[4:0])};
                busy <= 1'b0; done <= 1'b1; st <= C_IDLE;
            end
            default: ;
        endcase
    end

    function [31:0] sel_out(input [4:0] o);
        sel_out = (o < 5'd16) ? S[o[3:0]] : 32'd0;
    endfunction
endmodule
