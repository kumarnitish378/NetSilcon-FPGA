// =============================================================================
// NetSilcon-NF4x4 : one NEURON BLOCK (the "CLB" of the neuron fabric)
//
//   4 neurons = 4 int8 MAC lanes and its own weight RAM (2 banks x 64 words x 32 bit).
//   Inputs come from up to 8 source groups of 4 values, picked by the configuration.
//   The 4 raw 24-bit sums go to the fabric, whose ONE shared requantizer turns them into
//   int8 outputs while it commits the wave (a requantizer per block cost ~270 LUTs each).
//
//   ROUTING THROUGH MEMORY: every block holds its own copy of the source groups in a
//   small RAM (32 words x 32 bit: word 0..15 = committed block outputs, 16..19 = input
//   groups, 20 = zero). The fabric writes all copies at once (broadcast write port), and
//   the block reads its inputs by ADDRESS = source id. This replaces a 84-way input
//   multiplexer per block (about 1,900 LUTs each, measured with yosys) by one block RAM.
//
//   Per run with N = 4 * nsrc inputs (same scheme as the verified ns64 engine):
//     t = 0          read bias low byte   -> acc = bias_lo
//     t = 1          read bias high byte  -> acc += bias_hi * 256
//     t = 2..N+1     read weight i = t-2  -> acc += x_i * w_i
//     t = N+2, N+3   pipeline drain
//   done after t = N+3: acc_out holds the 4 sums until the next start.
//
//   Weight RAM word w of bank b at address {b, w}: lane l in bits 8l+7:8l.
//   word 0 = bias low bytes, word 1 = bias high bytes, word 2+i = weights from input i.
// =============================================================================
module nf_block #(parameter INIT = "wmem_00.mem") (
    input  wire         clk,
    input  wire         start,            // 1-clock pulse
    input  wire         bank,             // active bank (read)
    input  wire [2:0]   nsrc_m1,          // number of source groups - 1
    input  wire [39:0]  src,              // 8 x 5-bit source ids, source 0 in bits 4:0
    // source-group RAM write port (broadcast from the fabric to every block)
    input  wire         aw_we,
    input  wire [4:0]   aw_addr,
    input  wire [31:0]  aw_data,
    output reg          busy = 1'b0,
    output reg          done = 1'b0,      // 1-clock pulse, acc_out valid
    output wire [95:0]  acc_out,          // 4 x 24-bit sums, lane 0 in bits 23:0
    // weight RAM write port (loader), always into the bank that is not running
    input  wire         we,
    input  wire [6:0]   waddr,            // {bank, word}
    input  wire [31:0]  wdata
);
    localparam K_NONE = 2'd0, K_LO = 2'd1, K_HI = 2'd2, K_W = 2'd3;

    // ------------------------------------------------------------ weight RAM
    (* syn_ramstyle = "block_ram" *) reg [31:0] m [0:127] /* synthesis syn_ramstyle = "block_ram" */;
    reg  [31:0] rdata = 32'd0;
    reg  [5:0]  t = 6'd0;
    reg         run = 1'b0;
    initial $readmemh(INIT, m);                  // built-in model in bank 0, bank 1 zero
    always @(posedge clk) if (we) m[waddr] <= wdata;
    always @(posedge clk) if (run) rdata <= m[{bank, t}];

    // ------------------------------------------------------------ sequencer
    wire [5:0] n_in = {nsrc_m1, 2'b00} + 6'd4;     // 4 .. 32
    wire [1:0] k0 = !run ? K_NONE : (t == 6'd0) ? K_LO : (t == 6'd1) ? K_HI :
                    (t < n_in + 6'd2) ? K_W : K_NONE;
    always @(posedge clk) begin
        done <= 1'b0;
        if (start && !busy) begin busy <= 1'b1; run <= 1'b1; t <= 6'd0; end
        else if (run) begin
            if (t == n_in + 6'd3) begin run <= 1'b0; busy <= 1'b0; done <= 1'b1; end
            else t <= t + 6'd1;
        end
    end

    // ------------------------------------------------------------ input stream
    // weight i = t-2 is read at clock t, x_i must be valid one clock later:
    // the source-group RAM is read at clock t (address = source id of group i/4),
    // its registered output + the lane i%4 (delayed one clock) give x at t+1.
    (* syn_ramstyle = "block_ram" *) reg [31:0] am [0:31] /* synthesis syn_ramstyle = "block_ram" */;
    integer ai;
    initial for (ai = 0; ai < 32; ai = ai + 1) am[ai] = 32'd0;
    always @(posedge clk) if (aw_we) am[aw_addr] <= aw_data;
    wire [5:0]  wi  = t - 6'd2;
    wire [4:0]  sid = src[wi[4:2]*5 +: 5];
    wire [4:0]  sel = (sid < 5'd20) ? sid : 5'd20;
    reg  [31:0] grp = 32'd0;
    reg  [1:0]  lane_d = 2'd0;
    always @(posedge clk) if (run) begin grp <= am[sel]; lane_d <= wi[1:0]; end
    wire signed [7:0] x = grp[lane_d*8 +: 8];

    reg [1:0] k1 = K_NONE, k2 = K_NONE;
    always @(posedge clk) begin k1 <= k0; k2 <= k1; end

    // ------------------------------------------------------------ 4 MAC lanes
    reg [4*16-1:0] p = 0;
    reg [4*24-1:0] acc = 0;
    integer j;
    always @(posedge clk)
        if (k1 != K_NONE || k2 != K_NONE)
        for (j = 0; j < 4; j = j + 1) begin
            case (k1)
                K_W:     p[j*16 +: 16] <= x * $signed(rdata[j*8 +: 8]);
                K_HI:    p[j*16 +: 16] <= {rdata[j*8 +: 8], 8'h00};
                default: p[j*16 +: 16] <= {8'h00, rdata[j*8 +: 8]};
            endcase
            case (k2)
                K_LO:      acc[j*24 +: 24] <= {{8{p[j*16+15]}}, p[j*16 +: 16]};
                K_HI, K_W: acc[j*24 +: 24] <= acc[j*24 +: 24] + {{8{p[j*16+15]}}, p[j*16 +: 16]};
                default:   ;
            endcase
        end

    assign acc_out = acc;
endmodule
