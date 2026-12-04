// =============================================================================
// NetSilcon-6x4-8IO top : 8 -> 6 -> 6 -> 6 -> 6 -> 8, five pipelined layers
//
//   Same architecture as NetSilcon-6x4, with 8 inputs and 8 outputs.
//   * FAST = 0 (default, Tang Nano 20K): 2 multipliers per neuron in every layer
//       L1 PHASES=4, L2..L5 PHASES=3 -> 64 multipliers, result after 26 clocks,
//       a new input every 4 clocks.
//     FAST = 1 : fully parallel, 204 multipliers, result after 15 clocks, 1 input / clock
//     (bigger FPGA or ASIC). Both modes give bit-identical results.
//   * 204 int8 weights + 32 int16 biases + 5 shifts live in registers.
//     - At power-up they come from gen/weights.mem, gen/biases.mem, gen/netsilcon_params.vh
//     - The param_* port rewrites them at any time:
//       address 0..203 = weights, 204..235 = biases, 236..240 = layer shifts
//   * cls = index of the largest output (first one wins a tie): the chip's decision.
//
//   x_in  : x0 = [7:0] ... x7 = [63:56]      (each 0..127)
//   y_out : y0 = [7:0] ... y7 = [63:56]      (signed int8)
// =============================================================================
module netsilcon_top #(
    parameter FAST        = 0,
    parameter P1          = FAST ? 1 : 4,      // phases of the 8-input layer
    parameter P           = FAST ? 1 : 3,      // phases of the 6-input layers
    parameter WEIGHT_FILE = "weights.mem",
    parameter BIAS_FILE   = "biases.mem"
)(
    input  wire        clk,
    input  wire        in_valid,
    input  wire [63:0] x_in,
    output wire        out_valid,
    output wire [63:0] y_out,
    output reg  [2:0]  cls,                // decision: argmax of y_out
    // parameter write port (model update)
    input  wire        param_we,
    input  wire [7:0]  param_addr,
    input  wire [15:0] param_data
);
    `include "netsilcon_params.vh"

    // ------------------------------------------------------------ parameter registers
    reg [7:0]  w_mem [0:203];
    reg [15:0] b_mem [0:31];
    reg [3:0]  sh1 = SHIFT1, sh2 = SHIFT2, sh3 = SHIFT3, sh4 = SHIFT4, sh5 = SHIFT5;
    initial begin
        $readmemh(WEIGHT_FILE, w_mem);
        $readmemh(BIAS_FILE,   b_mem);
    end

    always @(posedge clk)
        if (param_we) begin
            if (param_addr < 8'd204)      w_mem[param_addr]          <= param_data[7:0];
            else if (param_addr < 8'd236) b_mem[param_addr - 8'd204] <= param_data;
            else case (param_addr)
                8'd236: sh1 <= param_data[3:0];
                8'd237: sh2 <= param_data[3:0];
                8'd238: sh3 <= param_data[3:0];
                8'd239: sh4 <= param_data[3:0];
                8'd240: sh5 <= param_data[3:0];
                default: ;
            endcase
        end

    // flatten into buses: layer L uses a contiguous slice
    wire [204*8-1:0] W;
    wire [32*16-1:0] B;
    genvar k;
    generate
        for (k = 0; k < 204; k = k + 1) begin : wflat assign W[k*8  +: 8]  = w_mem[k]; end
        for (k = 0; k < 32;  k = k + 1) begin : bflat assign B[k*16 +: 16] = b_mem[k]; end
    endgenerate

    // ------------------------------------------------------------ 5-stage pipeline
    //  weights:  L1 0..47   L2 48..83   L3 84..119   L4 120..155   L5 156..203
    //  biases :  L1 0..5    L2 6..11    L3 12..17    L4 18..23     L5 24..31
    wire [6*8-1:0] a1, a2, a3, a4;
    wire           v1, v2, v3, v4;
    nn_layer #(.N_IN(8), .N_OUT(6), .RELU(1), .PHASES(P1)) L1 (
        .clk(clk), .shift(sh1), .in_valid(in_valid), .x(x_in),
        .w(W[0*8   +: 48*8]), .b(B[0*16  +: 6*16]), .out_valid(v1), .y(a1));
    nn_layer #(.N_IN(6), .N_OUT(6), .RELU(1), .PHASES(P)) L2 (
        .clk(clk), .shift(sh2), .in_valid(v1), .x(a1),
        .w(W[48*8  +: 36*8]), .b(B[6*16  +: 6*16]), .out_valid(v2), .y(a2));
    nn_layer #(.N_IN(6), .N_OUT(6), .RELU(1), .PHASES(P)) L3 (
        .clk(clk), .shift(sh3), .in_valid(v2), .x(a2),
        .w(W[84*8  +: 36*8]), .b(B[12*16 +: 6*16]), .out_valid(v3), .y(a3));
    nn_layer #(.N_IN(6), .N_OUT(6), .RELU(1), .PHASES(P)) L4 (
        .clk(clk), .shift(sh4), .in_valid(v3), .x(a3),
        .w(W[120*8 +: 36*8]), .b(B[18*16 +: 6*16]), .out_valid(v4), .y(a4));
    nn_layer #(.N_IN(6), .N_OUT(8), .RELU(0), .PHASES(P)) L5 (
        .clk(clk), .shift(sh5), .in_valid(v4), .x(a4),
        .w(W[156*8 +: 48*8]), .b(B[24*16 +: 8*16]), .out_valid(out_valid), .y(y_out));

    // ------------------------------------------------------------ decision: argmax (combinational)
    integer i;
    reg signed [7:0] best;
    always @* begin
        cls = 3'd0; best = $signed(y_out[7:0]);
        for (i = 1; i < 8; i = i + 1)
            if ($signed(y_out[i*8 +: 8]) > best) begin best = $signed(y_out[i*8 +: 8]); cls = i[2:0]; end
    end
endmodule
