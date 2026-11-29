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
//     clock 1      : slice 0 (live input) * weights + bias  -> acc_r
//     clocks 2..P  : slice k (latched input) * weights + acc_r -> acc_r / acc_f
//     clock P+1    : ReLU, round, shift, clamp -> y
//   Latency P+1 clocks (P = 1: 2 clocks). A new input may arrive every P clocks.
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
    reg  [PW-1:0]    ph = 0;                          // slice being multiplied (0 = idle or first slice)
    reg  [N_IN*8-1:0] xr = 0;                         // latched input for slices 1..P-1
    reg              sv = 1'b0;                       // full sum registered, ready for activation
    wire             last = (PHASES == 1) ? 1'b1 : (ph == PHASES - 1);
    wire [19:0]      halfu = (20'd1 << shift) >> 1;   // rounding constant 2^(shift-1), 0 if shift=0
    initial begin out_valid = 1'b0; y = {N_OUT*8{1'b0}}; end

    always @(posedge clk) begin
        if (PHASES == 1) sv <= in_valid;
        else begin
            if (ph != 0)       ph <= last ? {PW{1'b0}} : ph + 1'b1;
            else if (in_valid) ph <= 1;
            sv <= (ph != 0) && last;
        end
        out_valid <= sv;
        if (in_valid && ph == 0) xr <= x;
    end

    genvar j;
    generate
        for (j = 0; j < N_OUT; j = j + 1) begin : neuron
            // ---- NM shared multipliers + adder tree; operands: slice ph of x (live) or xr (latched)
            wire [N_IN*8-1:0] src = (ph == 0) ? x : xr;
            wire [NM*8-1:0]   xs  = src[ph*NM*8 +: NM*8];
            wire [NM*8-1:0]   ws  = w[(j*N_IN + ph*NM)*8 +: NM*8];
            reg signed [19:0] psum;
            integer k;
            always @* begin
                psum = 20'sd0;
                for (k = 0; k < NM; k = k + 1)
                    psum = psum + $signed(xs[k*8 +: 8]) * $signed(ws[k*8 +: 8]);
            end

            wire signed [19:0] bias = {{4{b[j*16+15]}}, b[j*16 +: 16]};
            reg  signed [19:0] acc_r = 20'sd0;        // running partial sum
            wire signed [19:0] acc   = ((ph == 0) ? bias : acc_r) + psum;
            always @(posedge clk) acc_r <= acc;

            reg  signed [19:0] acc_f = 20'sd0;        // pipeline register: complete sum
            always @(posedge clk) if (PHASES == 1 || (ph != 0 && last)) acc_f <= acc;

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
