// =============================================================================
// NetSilcon-NF4x4 on the Tang Nano 20K (115200 8N1, same pins as 6x4 / 64x6)
//
//   A5 x0..x15  -> 5A y0..y15 lat_lo lat_hi        inference (19-byte reply)
//   C3 + 2,308-byte image + CRC-32 (LE)
//               -> 3C status crc32(LE, 4 bytes)    upload wiring + weights (6-byte reply)
//                  status 0 ok (new model active), 1 CRC error, 2 timeout (old model kept)
//   C5          -> 5C crc32(LE) source             which model runs (0 built-in, 1 uploaded)
//   C7          -> 7C                              clear the block states (recurrent nets)
//   LED0 = uploaded model active, LED1 = upload in progress, LED5 = alive (all active low)
// =============================================================================
module tangnano20k_nf #(parameter CLKS_PER_BIT = 234, parameter TIMEOUT = 27_000_000) (
    input  wire       clk,
    input  wire       uart_rx,
    output wire       uart_tx,
    output wire [5:0] leds
);
    `include "nf_builtin_crc.vh"            // localparam [31:0] BUILTIN_CRC

    wire       rx_valid; wire [7:0] rx_data;
    ns_uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (.clk(clk), .rx(uart_rx), .valid(rx_valid), .data(rx_data));
    reg        tx_start = 1'b0; reg [7:0] tx_data = 8'd0; wire tx_busy;
    ns_uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (.clk(clk), .start(tx_start), .data(tx_data), .tx(uart_tx), .busy(tx_busy));

    // ------------------------------------------------------------ loader + fabric
    reg        ld_start = 1'b0;
    wire       ld_active, cfg_we, glob_we, w_we, ld_done, ld_swap;
    wire [3:0] cfg_k, w_k; wire [63:0] cfg_d; wire [31:0] glob_d, w_d, ld_crc; wire [5:0] w_word; wire [1:0] ld_status;
    nf_loader #(.TIMEOUT(TIMEOUT)) u_ld (.clk(clk), .start(ld_start), .rx_valid(rx_valid), .rx_data(rx_data),
        .active(ld_active), .cfg_we(cfg_we), .cfg_k(cfg_k), .cfg_d(cfg_d), .glob_we(glob_we), .glob_d(glob_d),
        .w_we(w_we), .w_k(w_k), .w_word(w_word), .w_d(w_d), .done(ld_done), .swap(ld_swap),
        .status(ld_status), .image_crc(ld_crc));

    reg         f_start = 1'b0, f_clear = 1'b0; reg [127:0] x = 128'd0;
    wire        f_busy, f_done, f_bank; wire [127:0] y; wire [15:0] lat;
    nf_fabric u_f (.clk(clk), .start(f_start), .x_in(x), .busy(f_busy), .done(f_done), .y_out(y), .latency(lat),
        .clear(f_clear), .cfg_we(cfg_we), .cfg_k(cfg_k), .cfg_d(cfg_d), .glob_we(glob_we), .glob_d(glob_d),
        .w_we(w_we), .w_k(w_k), .w_word(w_word), .w_d(w_d), .swap(ld_swap), .bank(f_bank));

    // ------------------------------------------------------------ reply sender
    reg       go_send = 1'b0;
    reg [7:0] rb [0:18];
    reg [4:0] rlen = 5'd0, ri = 5'd0;
    reg       sending = 1'b0;
    always @(posedge clk) begin
        tx_start <= 1'b0;
        if (sending && !tx_busy && !tx_start) begin
            if (ri == rlen) sending <= 1'b0;
            else begin tx_data <= rb[ri]; tx_start <= 1'b1; ri <= ri + 5'd1; end
        end
        if (go_send) begin sending <= 1'b1; ri <= 5'd0; end
    end

    // ------------------------------------------------------------ command parser
    localparam S_IDLE = 3'd0, S_X = 3'd1, S_RUN = 3'd2, S_LOAD = 3'd3;
    reg [2:0]  st = S_IDLE;
    reg [4:0]  n = 5'd0;
    reg [31:0] act_crc = BUILTIN_CRC;
    reg        act_src = 1'b0;
    integer    i;
    always @(posedge clk) begin
        ld_start <= 1'b0; f_start <= 1'b0; f_clear <= 1'b0; go_send <= 1'b0;
        case (st)
            S_IDLE: if (rx_valid && !sending) begin
                case (rx_data)
                    8'hA5: begin st <= S_X; n <= 5'd0; end
                    8'hC3: begin ld_start <= 1'b1; st <= S_LOAD; end
                    8'hC5: begin
                        rb[0] <= 8'h5C; rb[1] <= act_crc[7:0]; rb[2] <= act_crc[15:8]; rb[3] <= act_crc[23:16];
                        rb[4] <= act_crc[31:24]; rb[5] <= {7'd0, act_src}; rlen <= 5'd6; go_send <= 1'b1;
                    end
                    8'hC7: begin f_clear <= 1'b1; rb[0] <= 8'h7C; rlen <= 5'd1; go_send <= 1'b1; end
                    default: ;
                endcase
            end
            S_X: if (rx_valid) begin
                x <= {rx_data, x[127:8]};                       // x0 first -> ends in bits 7:0
                n <= n + 5'd1;
                if (n == 5'd15) begin f_start <= 1'b1; st <= S_RUN; end
            end
            S_RUN: if (f_done) begin
                rb[0] <= 8'h5A;
                for (i = 0; i < 16; i = i + 1) rb[1 + i] <= y[i*8 +: 8];
                rb[17] <= lat[7:0]; rb[18] <= lat[15:8]; rlen <= 5'd19; go_send <= 1'b1; st <= S_IDLE;
            end
            S_LOAD: if (ld_done) begin
                if (ld_swap) begin act_crc <= ld_crc; act_src <= 1'b1; end
                rb[0] <= 8'h3C; rb[1] <= {6'd0, ld_status};
                rb[2] <= ld_crc[7:0]; rb[3] <= ld_crc[15:8]; rb[4] <= ld_crc[23:16]; rb[5] <= ld_crc[31:24];
                rlen <= 5'd6; go_send <= 1'b1; st <= S_IDLE;
            end
            default: st <= S_IDLE;
        endcase
    end

    reg [23:0] blink = 24'd0;
    always @(posedge clk) blink <= blink + 24'd1;
    assign leds = ~{blink[23], 3'b000, ld_active, act_src};
endmodule
