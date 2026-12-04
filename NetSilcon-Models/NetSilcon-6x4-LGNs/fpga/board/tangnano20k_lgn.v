// tangnano20k_lgn.v -- the four Exp-01 logic gate networks on one Tang Nano 20K, behind a UART.
//
// Protocol (115200 8N1):
//   PC -> FPGA  A5 sel fl fr rl rr        sel 0..3 = w180, w360, w720, w1440
//   FPGA -> PC  5A sel out                out = {3'b000, speed[1:0], steer[2:0]}
//   PC -> FPGA  A6                        info
//   FPGA -> PC  5A FF 04                  4 circuits on this chip
//
// The four cores are pure combinational logic. Their inputs come from registers that are
// loaded when a request is complete; the answer is sampled WAIT clocks later, so the long
// combinational path of the larger circuits has many clock periods to settle (multicycle).
// The cores themselves still contain no register, memory or multiplier.
`default_nettype none
module tangnano20k_lgn #(
    parameter CLKS_PER_BIT = 234,           // 27 MHz / 115200
    parameter WAIT         = 15             // clocks between loading the inputs and sampling (555 ns)
) (
    input  wire       clk,
    input  wire       uart_rx,
    output wire       uart_tx,
    output wire [5:0] leds                  // active low
);
    wire       rx_v; wire [7:0] rx_d;
    ns_uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) urx (.clk(clk), .rx(uart_rx), .valid(rx_v), .data(rx_d));

    reg  [7:0] fl = 0, fr = 0, rl = 0, rr = 0;
    reg  [1:0] sel = 0;
    reg  [7:0] buf_sel = 0, b0 = 0, b1 = 0, b2 = 0;
    reg  [2:0] n = 0;                       // bytes received after the header
    reg        hdr = 0;

    wire [1:0] sp0, sp1, sp2, sp3; wire [2:0] st0, st1, st2, st3;
    netsilcon_6x4_lgn_exp01_w180  c0 (.fl(fl), .fr(fr), .rl(rl), .rr(rr), .speed(sp0), .steer(st0));
    netsilcon_6x4_lgn_exp01_w360  c1 (.fl(fl), .fr(fr), .rl(rl), .rr(rr), .speed(sp1), .steer(st1));
    netsilcon_6x4_lgn_exp01_w720  c2 (.fl(fl), .fr(fr), .rl(rl), .rr(rr), .speed(sp2), .steer(st2));
    netsilcon_6x4_lgn_exp01_w1440 c3 (.fl(fl), .fr(fr), .rl(rl), .rr(rr), .speed(sp3), .steer(st3));
    reg  [4:0] mux;
    always @* case (sel)
        2'd0: mux = {sp0, st0};
        2'd1: mux = {sp1, st1};
        2'd2: mux = {sp2, st2};
        default: mux = {sp3, st3};
    endcase

    // reply: 3 bytes
    reg  [7:0] r0 = 0, r1 = 0, r2 = 0;
    reg  [1:0] tx_left = 0;
    reg        tx_go = 0;
    reg  [7:0] tx_d = 0;
    wire       tx_busy;
    ns_uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) utx (.clk(clk), .start(tx_go), .data(tx_d), .tx(uart_tx), .busy(tx_busy));

    reg  [4:0] wait_c = 0;
    reg        waiting = 0;
    reg  [4:0] last = 0;
    reg  [24:0] hb = 0;

    always @(posedge clk) begin
        hb    <= hb + 1'b1;
        tx_go <= 1'b0;
        // ---- receive
        if (rx_v) begin
            if (!hdr) begin
                if (rx_d == 8'hA5) begin hdr <= 1; n <= 0; end
                else if (rx_d == 8'hA6 && tx_left == 0) begin r0 <= 8'h5A; r1 <= 8'hFF; r2 <= 8'h04; tx_left <= 3; end
            end else begin
                case (n)
                    3'd0: buf_sel <= rx_d;
                    3'd1: b0 <= rx_d;
                    3'd2: b1 <= rx_d;
                    3'd3: b2 <= rx_d;
                    default: ;
                endcase
                n <= n + 1'b1;
                if (n == 3'd4) begin                       // last byte (rr): load the core inputs
                    fl <= b0; fr <= b1; rl <= b2; rr <= rx_d; sel <= buf_sel[1:0];
                    hdr <= 0; waiting <= 1; wait_c <= 0;
                end
            end
        end
        // ---- settle, then sample
        if (waiting) begin
            wait_c <= wait_c + 1'b1;
            if (wait_c == WAIT) begin
                waiting <= 0; last <= mux;
                r0 <= 8'h5A; r1 <= {6'd0, sel}; r2 <= {3'd0, mux}; tx_left <= 3;
            end
        end
        // ---- send
        if (tx_left != 0 && !tx_busy && !tx_go) begin
            tx_go <= 1'b1;
            tx_d  <= (tx_left == 3) ? r0 : (tx_left == 2) ? r1 : r2;
            tx_left <= tx_left - 1'b1;
        end
    end
    assign leds = ~{last, hb[24]};
endmodule
`default_nettype wire
