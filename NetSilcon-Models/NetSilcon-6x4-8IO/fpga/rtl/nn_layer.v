// =============================================================================
// NetSilcon-6x4-8IO : one neural network layer (same maths as NetSilcon-6x4)
//
//   For every neuron j (all neurons work at the same time):
//     acc_j = bias_j + sum_i( x_i * w_ji )            20-bit signed
//     hidden layer : acc_j = (acc_j < 0) ? 0 : acc_j  ReLU via the sign bit
//     y_j  = (acc_j + 2^(shift-1)) >>> shift          round + requantize
//     y_j  = clamp to 0..127 (hidden) or -128..127 (output)
//
//   PHASES = P (any divisor of N_IN): each neuron has N_IN/P multipliers and
//   uses them P times, one slice of the inputs per clock.
//     clock 1      : select slice 0 of the live input + its weights -> operand registers
//     clocks 2..P  : select slice k of the latched input; multiply the slice selected
//                    one clock before: bias or acc_r + products -> acc_r
//     clock P+1    : multiply the last slice: acc_r + products -> acc_f
//     clock P+2    : ReLU, round, shift, clamp -> y
//   Latency P+2 clocks (P = 1: 3 clocks). A new input may arrive every P clocks.
//   The operand registers (xs_r, ws_r) keep the slice selector out of the
//   multiply-add path: Gowin timing on the Tang Nano 20K went from 27.17 MHz
//   (selector + multiplier + adders in one clock) to the value in the README.
//   NetSilcon-6x4 used P = 2 everywhere; this design uses 2 multipliers per neuron
//   in every layer: P = 4 for the 8-input layer, P = 3 for the 6-input layers.
//   Every P gives bit-identical results.
//
//   Weight layout: w[(j*N_IN + i)*8 +: 8] = weight from input i to neuron j
// =============================================================================
module nn_layer #(
    parameter N_IN   = 6,
    parameter N_OUT  = 6,
    parameter RELU   = 1,        // 1 = hidden layer (ReLU, 0..127), 0 = output layer (signed)
    parameter PHASES = 1         // must divide N_IN, at most 8
)(
    input  wire                     clk,
    input  wire                     in_valid,
    input  wire [N_IN*8-1:0]        x,        // N_IN signed 8-bit activations
    input  wire [N_IN*N_OUT*8-1:0]  w,        // signed 8-bit weights
    input  wire [N_OUT*16-1:0]      b,        // signed 16-bit biases
    input  wire [3:0]               shift,    // requantization right-shift (0..15)
    output reg                      out_valid,
    output reg  [N_OUT*8-1:0]       y
);
    localparam integer NM = N_IN / PHASES;            // multipliers per neuron
    localparam integer PW = (PHASES > 1) ? $clog2(PHASES) : 1;

    // ------------------------------------------------------------ phase control
    reg  [PW-1:0]    ph = 0;                          // slice being selected (0 = idle or first slice)
    reg  [N_IN*8-1:0] xr = 0;                         // latched input for slices 1..P-1
    reg              d_first = 1'b1;                  // operands in xs_r/ws_r are slice 0 (start from the bias)
    reg              d_fin = 1'b0;                    // operands in xs_r/ws_r are the last slice of an input
    reg              sv = 1'b0;                       // full sum registered, ready for activation
    wire             last = (PHASES == 1) ? 1'b1 : (ph == PHASES - 1);
    wire [19:0]      halfu = (20'd1 << shift) >> 1;   // rounding constant 2^(shift-1), 0 if shift=0
    initial begin out_valid = 1'b0; y = {N_OUT*8{1'b0}}; end

    always @(posedge clk) begin
        if (PHASES > 1) begin
            if (ph != 0)       ph <= last ? {PW{1'b0}} : ph + 1'b1;
            else if (in_valid) ph <= 1;
        end
        d_first   <= (ph == 0);
        d_fin     <= (PHASES == 1) ? in_valid : ((ph != 0) && last);
        sv        <= d_fin;
        out_valid <= sv;
        if (in_valid && ph == 0) xr <= x;
    end

    // ---- operand select (one clock ahead of the multipliers): slice ph of x (live) or xr (latched)
    wire [N_IN*8-1:0] src = (ph == 0) ? x : xr;
    reg  [NM*8-1:0]   xs_r = 0;
    always @(posedge clk) xs_r <= src[ph*NM*8 +: NM*8];

    genvar j;
    generate
        for (j = 0; j < N_OUT; j = j + 1) begin : neuron
            reg  [NM*8-1:0] ws_r = 0;
            always @(posedge clk) ws_r <= w[(j*N_IN + ph*NM)*8 +: NM*8];

            // ---- NM shared multipliers + adder tree, from registers
            reg signed [19:0] psum;
            integer k;
            always @* begin
                psum = 20'sd0;
                for (k = 0; k < NM; k = k + 1)
                    psum = psum + $signed(xs_r[k*8 +: 8]) * $signed(ws_r[k*8 +: 8]);
            end

            wire signed [19:0] bias = {{4{b[j*16+15]}}, b[j*16 +: 16]};
            reg  signed [19:0] acc_r = 20'sd0;        // running partial sum
            wire signed [19:0] acc   = (d_first ? bias : acc_r) + psum;
            always @(posedge clk) acc_r <= acc;

            reg  signed [19:0] acc_f = 20'sd0;        // pipeline register: complete sum
            always @(posedge clk) if (d_fin) acc_f <= acc;

            // ---- activation + requantization (next clock)
            wire signed [19:0] act = (RELU && acc_f[19]) ? 20'sd0 : acc_f;   // ReLU: sign bit set -> 0
            wire signed [19:0] v   = (act + $signed(halfu)) >>> shift;
            wire        [7:0]  q   = RELU ? ((v > 127)  ? 8'd127 : v[7:0])
                                          : ((v > 127)  ? 8'h7F   :
                                             (v < -128) ? 8'h80   : v[7:0]);
            always @(posedge clk)
                if (sv) y[j*8 +: 8] <= q;
        end
    endgenerate
endmodule
