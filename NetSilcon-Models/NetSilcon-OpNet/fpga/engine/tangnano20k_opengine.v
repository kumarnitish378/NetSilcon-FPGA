// NetSilcon-OpNet loadable equation engine: Tang Nano 20K top, USB UART 115200 8N1.
// One bitstream for any short-constant equation: programs are uploaded at run time into 4 slots.
//
//   E1 slot x0..x15 chk            -> E2 slot y0 y1 y2 y3 cyc_lo cyc_hi chk     run a program
//                                  -> E3                                       bad checksum / empty slot
//   EA slot n_lo n_hi [12 x n] crc32[4]  -> EB slot status crc32[4] chk         upload a program
//                                          status 0 ok, 1 CRC mismatch (slot left empty), 2 too long
//   E5                             -> E6 [valid n_lo n_hi crc32[4]] x 4 chk     what is loaded
// chk = sum of the bytes between the command byte and chk, mod 256.
module tangnano20k_opengine #(parameter CLKS_PER_BIT = 234) (
    input wire clk, input wire uart_rx, output wire uart_tx, output wire [5:0] leds);

    wire rx_v; wire [7:0] rx_d;
    ns_uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) urx (.clk(clk), .rx(uart_rx), .valid(rx_v), .data(rx_d));
    reg tx_go = 1'b0; reg [7:0] tx_d = 8'd0; wire tx_busy;
    ns_uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) utx (.clk(clk), .start(tx_go), .data(tx_d), .tx(uart_tx), .busy(tx_busy));

    // ---------------- engine
    reg pw_we = 1'b0; reg [9:0] pw_addr = 10'd0; reg [95:0] pw_data = 96'd0;
    reg in_we = 1'b0; reg [3:0] in_addr = 4'd0; reg [7:0] in_data = 8'd0;
    reg start = 1'b0; reg [1:0] slot = 2'd0;
    wire busy, done; wire signed [7:0] y0, y1, y2, y3; wire [15:0] cycles;
    opnet_engine eng (.clk(clk), .pw_we(pw_we), .pw_addr(pw_addr), .pw_data(pw_data),
        .in_we(in_we), .in_addr(in_addr), .in_data(in_data), .start(start), .slot(slot),
        .busy(busy), .done(done), .y0(y0), .y1(y1), .y2(y2), .y3(y3), .cycles(cycles));

    // ---------------- slot table
    reg [3:0]  valid = 4'd0;
    reg [8:0]  len0 = 0, len1 = 0, len2 = 0, len3 = 0;
    reg [31:0] crc0 = 0, crc1 = 0, crc2 = 0, crc3 = 0;

    function [31:0] crc_byte(input [31:0] c, input [7:0] b);
        integer k; reg [31:0] x;
        begin
            x = c ^ {24'd0, b};
            for (k = 0; k < 8; k = k + 1) x = x[0] ? ((x >> 1) ^ 32'hEDB88320) : (x >> 1);
            crc_byte = x;
        end
    endfunction

    // ---------------- protocol
    localparam R_CMD = 4'd0, R_SLOT = 4'd1, R_IN = 4'd2, R_CHK = 4'd3, R_RUN = 4'd4, R_WAIT = 4'd5,
               L_SLOT = 4'd6, L_NLO = 4'd7, L_NHI = 4'd8, L_DATA = 4'd9, L_CRC = 4'd10, SEND = 4'd11;
    reg [3:0]  st = R_CMD;
    reg [7:0]  sum = 8'd0;
    reg [4:0]  idx = 5'd0;
    reg signed [7:0] xin [0:15];
    reg [8:0]  n = 9'd0, wcount = 9'd0;
    reg [3:0]  bcount = 4'd0;
    reg [31:0] crc = 32'hFFFFFFFF, rx_crc = 32'd0;
    reg [1:0]  lslot = 2'd0;
    // reply buffer
    reg [7:0]  out [0:31];
    reg [5:0]  n_out = 6'd0, k = 6'd0;
    reg [7:0]  runs = 8'd0;
    reg [24:0] hb = 25'd0;
    always @(posedge clk) hb <= hb + 1'b1;
    assign leds = ~{runs[3:0], busy, hb[24]};

    integer i;
    initial for (i = 0; i < 16; i = i + 1) xin[i] = 0;

    wire [8:0] slot_len = (slot == 2'd0) ? len0 : (slot == 2'd1) ? len1 : (slot == 2'd2) ? len2 : len3;
    wire [31:0] fin_crc = ~crc;

    always @(posedge clk) begin
        tx_go <= 1'b0; pw_we <= 1'b0; in_we <= 1'b0; start <= 1'b0;
        case (st)
            R_CMD: if (rx_v) begin
                if (rx_d == 8'hE1) begin st <= R_SLOT; end
                else if (rx_d == 8'hEA) begin st <= L_SLOT; end
                else if (rx_d == 8'hE5) begin
                    out[0] <= 8'hE6;
                    out[1] <= {7'd0, valid[0]}; out[2] <= len0[7:0]; out[3] <= {7'd0, len0[8]};
                    out[4] <= crc0[7:0]; out[5] <= crc0[15:8]; out[6] <= crc0[23:16]; out[7] <= crc0[31:24];
                    out[8] <= {7'd0, valid[1]}; out[9] <= len1[7:0]; out[10] <= {7'd0, len1[8]};
                    out[11] <= crc1[7:0]; out[12] <= crc1[15:8]; out[13] <= crc1[23:16]; out[14] <= crc1[31:24];
                    out[15] <= {7'd0, valid[2]}; out[16] <= len2[7:0]; out[17] <= {7'd0, len2[8]};
                    out[18] <= crc2[7:0]; out[19] <= crc2[15:8]; out[20] <= crc2[23:16]; out[21] <= crc2[31:24];
                    out[22] <= {7'd0, valid[3]}; out[23] <= len3[7:0]; out[24] <= {7'd0, len3[8]};
                    out[25] <= crc3[7:0]; out[26] <= crc3[15:8]; out[27] <= crc3[23:16]; out[28] <= crc3[31:24];
                    out[29] <= valid[0] + valid[1] + valid[2] + valid[3] + len0[7:0] + len0[8] + len1[7:0] + len1[8]
                             + len2[7:0] + len2[8] + len3[7:0] + len3[8]
                             + crc0[7:0] + crc0[15:8] + crc0[23:16] + crc0[31:24] + crc1[7:0] + crc1[15:8] + crc1[23:16] + crc1[31:24]
                             + crc2[7:0] + crc2[15:8] + crc2[23:16] + crc2[31:24] + crc3[7:0] + crc3[15:8] + crc3[23:16] + crc3[31:24];
                    n_out <= 6'd30; k <= 6'd0; st <= SEND;
                end
            end
            // ---------------- run
            R_SLOT: if (rx_v) begin slot <= rx_d[1:0]; sum <= rx_d; idx <= 5'd0; st <= (rx_d > 8'd3) ? R_CMD : R_IN; end
            R_IN: if (rx_v) begin
                xin[idx[3:0]] <= rx_d; sum <= sum + rx_d; idx <= idx + 1'b1;
                if (idx == 5'd15) st <= R_CHK;
            end
            R_CHK: if (rx_v) begin
                if (rx_d == sum && valid[slot]) begin idx <= 5'd0; st <= R_RUN; end
                else begin out[0] <= 8'hE3; n_out <= 6'd1; k <= 6'd0; st <= SEND; end
            end
            R_RUN: begin                                          // write the 16 inputs, then start
                if (idx < 5'd16) begin in_we <= 1'b1; in_addr <= idx[3:0]; in_data <= xin[idx[3:0]]; idx <= idx + 1'b1; end
                else begin start <= 1'b1; st <= R_WAIT; end
            end
            R_WAIT: if (done) begin
                out[0] <= 8'hE2; out[1] <= {6'd0, slot}; out[2] <= y0; out[3] <= y1; out[4] <= y2; out[5] <= y3;
                out[6] <= cycles[7:0]; out[7] <= cycles[15:8];
                out[8] <= {6'd0, slot} + y0 + y1 + y2 + y3 + cycles[7:0] + cycles[15:8];
                n_out <= 6'd9; k <= 6'd0; runs <= runs + 1'b1; st <= SEND;
            end
            // ---------------- upload
            L_SLOT: if (rx_v) begin lslot <= rx_d[1:0]; st <= L_NLO; end
            L_NLO: if (rx_v) begin n[7:0] <= rx_d; st <= L_NHI; end
            L_NHI: if (rx_v) begin
                n[8] <= rx_d[0]; wcount <= 9'd0; bcount <= 4'd0; crc <= 32'hFFFFFFFF;
                valid[lslot] <= 1'b0;
                st <= ({rx_d[0], n[7:0]} == 9'd0) ? L_CRC : L_DATA;
                idx <= 5'd0;
            end
            L_DATA: if (rx_v) begin
                pw_data <= {rx_d, pw_data[95:8]};                 // little-endian: first byte ends lowest
                crc <= crc_byte(crc, rx_d);
                if (bcount == 4'd11) begin
                    bcount <= 4'd0;
                    pw_we <= 1'b1; pw_addr <= {lslot, wcount[7:0]};
                    wcount <= wcount + 1'b1;
                    if (wcount + 1'b1 == n) st <= L_CRC;
                end else bcount <= bcount + 1'b1;
            end
            L_CRC: if (rx_v) begin
                rx_crc <= {rx_d, rx_crc[31:8]};
                idx <= idx + 1'b1;
                if (idx == 5'd3) begin
                    out[0] <= 8'hEB; out[1] <= {6'd0, lslot};
                    out[3] <= fin_crc[7:0]; out[4] <= fin_crc[15:8]; out[5] <= fin_crc[23:16]; out[6] <= fin_crc[31:24];
                    if (n > 9'd256) out[2] <= 8'd2;
                    else if ({rx_d, rx_crc[31:8]} != fin_crc) out[2] <= 8'd1;
                    else begin
                        out[2] <= 8'd0; valid[lslot] <= 1'b1;
                        case (lslot) 2'd0: begin len0 <= n; crc0 <= fin_crc; end 2'd1: begin len1 <= n; crc1 <= fin_crc; end
                                     2'd2: begin len2 <= n; crc2 <= fin_crc; end default: begin len3 <= n; crc3 <= fin_crc; end endcase
                    end
                    n_out <= 6'd8; k <= 6'd0; st <= 4'd12;           // checksum computed next clock
                end
            end
            4'd12: begin out[7] <= out[1] + out[2] + out[3] + out[4] + out[5] + out[6]; st <= SEND; end
            // ---------------- reply
            SEND: if (!tx_busy && !tx_go) begin
                if (k == n_out) st <= R_CMD;
                else begin tx_d <= out[k]; tx_go <= 1'b1; k <= k + 1'b1; end
            end
            default: st <= R_CMD;
        endcase
    end
endmodule
