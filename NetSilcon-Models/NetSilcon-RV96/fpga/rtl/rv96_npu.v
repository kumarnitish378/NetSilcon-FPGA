// =============================================================================
// NetSilcon-RV96 : the NPU, a 96-lane int8 MAC array with ONE operation, the tile
//
//   for lane j in 0..95:
//       acc_j = bias_j + sum_{i < n_in} x[x_addr + i] * w[w_base + 2 + i][j]      (24-bit)
//   for k < n_out:  act[y_addr + k] = requant(acc_k, shift, relu)
//
// The RISC-V controller writes the tile registers and pulses start; the
// registers are copied at start, so the CPU may already write the next tile
// while this one runs. Network shape = the list of tiles the firmware issues.
//
// Timing per tile (clock t from start):
//   t = 0         weight address w_base     (bias low byte)
//   t = 1         w_base + 1                (bias high byte)
//   t = 2..n_in+1 w_base + t, act address x_addr + t - 2   -> one input to all lanes
//   t = n_in+3    last accumulate -> drain: all 96 sums copied into a shift chain,
//                 one sum per clock through the shared requantizer into the act RAM
//   = (n_in + 4) + (n_out + 3) clocks. The drain also keeps the argmax of the outputs
//   (a language model then picks its next character without reading all logits).
//
// Long layers (more inputs than one tile holds) are split into chunks:
//   keep = 1     the bias rows ADD to the sums instead of starting them (chunks after the first
//                carry zero bias rows), so the sums continue from the previous tile
//   no_drain = 1 the tile ends after the last multiply-add: sums kept, nothing written
//   = n_in + 4 clocks.
//
// Memories: weight RAM 24 block RAMs of 512 x 32 (RAM b = lanes 4b..4b+3, lane
// 4b+k in bits 8k+7:8k), act RAM 2048 x 8. While busy the NPU owns both read
// ports and the act write port; when idle the CPU uses them.
// =============================================================================
module rv96_npu (
    input  wire         clk,
    // tile registers (copied at start)
    input  wire         start,
    input  wire [8:0]   w_base,
    input  wire [9:0]   n_in,           // 1..510
    input  wire [10:0]  x_addr,
    input  wire [10:0]  y_addr,
    input  wire [6:0]   n_out,          // 1..96
    input  wire [4:0]   shift,
    input  wire         relu,
    input  wire         keep,           // add to the sums of the previous tile
    input  wire         no_drain,       // keep the sums, write nothing
    output reg          busy = 1'b0,
    output reg  [6:0]   amax_idx = 0,   // argmax of the last tile's outputs (first one on ties)
    output reg  [7:0]   amax_val = 0,
    // CPU port to the act RAM (read latency 1), used only while idle
    input  wire         c_act_we,
    input  wire [10:0]  c_act_addr,
    input  wire [7:0]   c_act_wdata,
    output wire [7:0]   act_q,
    // CPU write port to the weight RAM
    input  wire         c_w_we,
    input  wire [4:0]   c_w_bank,       // 0..23
    input  wire [8:0]   c_w_addr,
    input  wire [31:0]  c_w_wdata
);
    localparam K_NONE = 2'd0, K_LO = 2'd1, K_HI = 2'd2, K_W = 2'd3;

    // ------------------------------------------------------------ latched tile
    reg [8:0]  r_wb = 0;  reg [9:0]  r_ni = 0;  reg [10:0] r_xa = 0, r_ya = 0;
    reg [6:0]  r_no = 0;  reg [4:0]  r_sh = 0;  reg        r_rl = 0;
    reg        r_kp = 0;  reg        r_nd = 0;
    reg        run = 1'b0, drain = 1'b0;
    reg [9:0]  t  = 0;
    reg [6:0]  oc = 0;

    wire at_end = run && (t == r_ni + 10'd3);
    always @(posedge clk) begin
        if (start && !busy) begin
            busy <= 1'b1; run <= 1'b1; t <= 0;
            r_wb <= w_base; r_ni <= n_in; r_xa <= x_addr; r_ya <= y_addr;
            r_no <= n_out;  r_sh <= shift; r_rl <= relu; r_kp <= keep; r_nd <= no_drain;
        end else if (run) begin
            if (at_end) begin run <= 1'b0; oc <= 0; if (r_nd) busy <= 1'b0; else drain <= 1'b1; end
            else t <= t + 10'd1;
        end else if (drain) begin
            if (oc == r_no + 7'd2) begin drain <= 1'b0; busy <= 1'b0; end
            else oc <= oc + 7'd1;
        end
    end

    wire [1:0] k0 = !run ? K_NONE : (t == 10'd0) ? K_LO : (t == 10'd1) ? K_HI :
                    (t < r_ni + 10'd2) ? K_W : K_NONE;
    reg  [1:0] k1 = K_NONE, k2 = K_NONE;
    always @(posedge clk) begin k1 <= k0; k2 <= k1; end

    // ------------------------------------------------------------ weight RAM
    wire [767:0] wq;
    wire [8:0]   w_ra = r_wb + t[8:0];
    genvar b;
    generate for (b = 0; b < 24; b = b + 1) begin : wram
        rv96_wram_blk u (.clk(clk), .we(c_w_we && c_w_bank == b), .waddr(c_w_addr),   // writes also while busy (copy engine)
                         .wdata(c_w_wdata), .re(run), .raddr(w_ra), .rdata(wq[b*32 +: 32]));
    end endgenerate

    // ------------------------------------------------------------ act RAM
    wire [7:0]  yq;                                       // requantizer output
    wire        n_we   = drain && oc >= 7'd3;             // oc = 3 .. n_out + 2
    wire [10:0] n_wa   = r_ya + {4'd0, oc} - 11'd3;
    wire [10:0] n_ra   = r_xa + {1'b0, t} - 11'd2;
    rv96_act_ram u_act (.clk(clk),
        .we(busy ? n_we : c_act_we), .waddr(busy ? n_wa : c_act_addr),
        .wdata(busy ? yq : c_act_wdata),
        .raddr(busy ? n_ra : c_act_addr), .rdata(act_q));
    wire signed [7:0] x = act_q;                          // valid with the weight data

    // ------------------------------------------------------------ 96 MAC lanes
    // One process over flat vectors (same hardware as 96 instances, much faster in Icarus).
    // The sums are cleared (synchronous reset, no logic in the adder path) in the first clock of a
    // tile unless keep is set; bias, then products, are added from t = 2.
    reg [96*16-1:0] p_v   = 0;
    reg [96*24-1:0] acc_v = 0;
    wire            clr   = run && t == 10'd0 && !r_kp;
    integer j;
    always @(posedge clk)
        if (k1 != K_NONE)
        for (j = 0; j < 96; j = j + 1)
            case (k1)
                K_W:     p_v[j*16 +: 16] <= x * $signed(wq[j*8 +: 8]);
                K_HI:    p_v[j*16 +: 16] <= {wq[j*8 +: 8], 8'h00};      // signed high byte * 256
                default: p_v[j*16 +: 16] <= {8'h00, wq[j*8 +: 8]};      // unsigned low byte
            endcase
    always @(posedge clk)
        for (j = 0; j < 96; j = j + 1)
            if (clr)                acc_v[j*24 +: 24] <= 24'd0;
            else if (k2 != K_NONE)  acc_v[j*24 +: 24] <= acc_v[j*24 +: 24] + {{8{p_v[j*16+15]}}, p_v[j*16 +: 16]};

    // ------------------------------------------------------------ drain: chain + requantizer
    // oc = 0: chain <= all sums; head = sum k at oc = k + 1; y valid at oc = k + 3
    reg [96*24-1:0] chain = 0;
    always @(posedge clk)
        if (drain && oc == 7'd0) chain <= acc_v;
        else if (drain)          chain <= {24'd0, chain[96*24-1:24]};
    rv96_requant u_rq (.clk(clk), .acc_in(chain[23:0]), .s(r_sh), .relu(r_rl), .y(yq));

    // running argmax over the bytes written (signed; strictly greater, so the first wins ties)
    always @(posedge clk)
        if (n_we && (oc == 7'd3 || $signed(yq) > $signed(amax_val))) begin
            amax_val <= yq; amax_idx <= oc - 7'd3;
        end
endmodule


// ------------------------------------------------------------------ requantizer (2 clocks)
//   a = relu ? max(acc, 0) : acc;  v = (a + 2^(s-1)) >>> s;  clamp 0..127 or -128..127
module rv96_requant (
    input  wire               clk,
    input  wire signed [23:0] acc_in,
    input  wire        [4:0]  s,
    input  wire               relu,
    output reg         [7:0]  y = 8'd0
);
    wire signed [24:0] act  = (relu && acc_in[23]) ? 25'sd0 : {acc_in[23], acc_in};
    wire signed [24:0] half = (s == 5'd0) ? 25'sd0 : (25'sd1 <<< (s - 5'd1));
    reg  signed [24:0] sum  = 25'sd0;
    reg         [4:0]  s_d  = 5'd0;
    reg                r_d  = 1'b0;
    always @(posedge clk) begin sum <= act + half; s_d <= s; r_d <= relu; end
    wire signed [24:0] v = sum >>> s_d;
    always @(posedge clk)
        if (r_d) y <= (v > 25'sd127) ? 8'd127 : v[7:0];
        else     y <= (v > 25'sd127) ? 8'h7F : (v < -25'sd128) ? 8'h80 : v[7:0];
endmodule


// ------------------------------------------------------------------ memories
// Plain simple-dual-port RAMs (no byte enables) so Gowin maps them to block RAM.
module rv96_wram_blk (
    input  wire        clk,
    input  wire        we,
    input  wire [8:0]  waddr,
    input  wire [31:0] wdata,
    input  wire        re,
    input  wire [8:0]  raddr,
    output reg  [31:0] rdata
);
    (* syn_ramstyle = "block_ram" *) reg [31:0] m [0:511] /* synthesis syn_ramstyle = "block_ram" */;
    integer i;
    initial for (i = 0; i < 512; i = i + 1) m[i] = 32'd0;
    always @(posedge clk) if (we) m[waddr] <= wdata;
    always @(posedge clk) if (re) rdata <= m[raddr];
endmodule

module rv96_act_ram (
    input  wire        clk,
    input  wire        we,
    input  wire [10:0] waddr,
    input  wire [7:0]  wdata,
    input  wire [10:0] raddr,
    output reg  [7:0]  rdata
);
    (* syn_ramstyle = "block_ram" *) reg [7:0] m [0:2047] /* synthesis syn_ramstyle = "block_ram" */;
    integer i;
    // two halves per pass: Gowin synthesis stops loops after 2000 iterations
    initial for (i = 0; i < 1024; i = i + 1) begin m[i] = 8'd0; m[i + 1024] = 8'd0; end
    always @(posedge clk) if (we) m[waddr] <= wdata;
    always @(posedge clk) rdata <= m[raddr];
endmodule
