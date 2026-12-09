// =============================================================================
// NetSilcon-RV96 SDRAM step 1 on the Tang Nano 20K: fill the built-in SDRAM with
// an address pattern and read it all back, commanded over the UART (115200).
//
//   'Q'                      -> 'q' init_done refreshes[4] chk
//   'D' d                    -> 'd' d chk     read capture delay 0..3 (board 0 = default, simulation model 1)
//   'T' seed[4] n[3]         -> 'T' errors[4] first_addr[4] expected[4] got[4]
//                               fill_clocks[4] check_clocks[4] refreshes[4] chk
//      n = number of 32-byte bursts from address 0 (262,144 = all 8 MB)
//      word at word address a: {a[10:0], a[20:0]} ^ seed   (low 21 bits unique per address)
//   chk = sum of the reply bytes after the reply code, & 0xFF. Little endian.
// LEDs (active low): 0 SDRAM ready, 1 test running, 2 an error was seen, 5 heartbeat.
// =============================================================================
module tangnano20k_sdram #(
    parameter CLKS_PER_BIT = 234,
    parameter INIT_CLOCKS = 5400
) (
    input  wire        clk,
    input  wire        uart_rx,
    output wire        uart_tx,
    output wire [5:0]  leds,
    // built-in SDRAM (these port names connect to the SDRAM inside the GW2AR-18)
    output wire        O_sdram_clk,
    output wire        O_sdram_cke,
    output wire        O_sdram_cs_n,
    output wire        O_sdram_cas_n,
    output wire        O_sdram_ras_n,
    output wire        O_sdram_wen_n,
    inout  wire [31:0] IO_sdram_dq,
    output wire [10:0] O_sdram_addr,
    output wire [1:0]  O_sdram_ba,
    output wire [3:0]  O_sdram_dqm
);
    reg [7:0] por = 8'd0;
    always @(posedge clk) if (!por[7]) por <= por + 8'd1;
    wire resetn = por[7];

    // ------------------------------------------------------------ SDRAM controller
    wire ready, ack, wtake, rvalid; wire [2:0] wword, rcnt; wire [31:0] rdata, refreshes;
    reg  req = 1'b0, we = 1'b0; reg [17:0] baddr = 0;
    reg  [31:0] seed = 0;
    wire [20:0] wa = {baddr, wword};
    wire [31:0] wdata = {wa[10:0], wa} ^ seed;
    reg [1:0] rd_dly = 2'd0;   // board: 0 (measured 10 Dec 2026); the simulation model needs 1 ('D' command)
    rv96_sdram #(.INIT_CLOCKS(INIT_CLOCKS)) sd (.clk(clk), .resetn(resetn),
        .ready(ready), .req(req), .ack(ack), .we(we), .baddr(baddr), .rd_dly(rd_dly), .wdata(wdata), .wtake(wtake), .wword(wword),
        .rvalid(rvalid), .rdata(rdata), .rcnt(rcnt), .refreshes(refreshes),
        .sd_clk(O_sdram_clk), .sd_cke(O_sdram_cke), .sd_cs_n(O_sdram_cs_n), .sd_ras_n(O_sdram_ras_n),
        .sd_cas_n(O_sdram_cas_n), .sd_we_n(O_sdram_wen_n), .sd_addr(O_sdram_addr), .sd_ba(O_sdram_ba),
        .sd_dqm(O_sdram_dqm), .sd_dq(IO_sdram_dq));

    // ------------------------------------------------------------ test engine
    localparam T_IDLE = 3'd0, T_FILL = 3'd1, T_FWAIT = 3'd2, T_CHECK = 3'd3, T_CWAIT = 3'd4, T_DONE = 3'd5;
    reg [2:0]  ts = T_IDLE;
    reg        go = 1'b0;
    reg [18:0] nb = 0;
    reg [31:0] errors = 0, first_addr = 0, first_exp = 0, first_got = 0, fill_clk = 0, check_clk = 0;
    wire [20:0] ra = {baddr, rcnt};
    wire [31:0] rexp = {ra[10:0], ra} ^ seed;
    always @(posedge clk) begin
        req <= 1'b0;
        case (ts)
            T_IDLE: if (go) begin
                ts <= T_FILL; baddr <= 0; errors <= 0; first_addr <= 32'hFFFF_FFFF;
                first_exp <= 0; first_got <= 0; fill_clk <= 0; check_clk <= 0;
            end
            T_FILL: begin                               // hold the request until it is taken
                fill_clk <= fill_clk + 1;
                we <= 1'b1;
                if (ack) ts <= T_FWAIT; else req <= 1'b1;
            end
            T_FWAIT: begin                              // wait until the burst is done
                fill_clk <= fill_clk + 1;
                if (ready) begin
                    if ({1'b0, baddr} + 19'd1 == nb) begin ts <= T_CHECK; baddr <= 0; end
                    else begin baddr <= baddr + 18'd1; ts <= T_FILL; end
                end
            end
            T_CHECK: begin
                check_clk <= check_clk + 1;
                we <= 1'b0;
                if (ack) ts <= T_CWAIT; else req <= 1'b1;
            end
            T_CWAIT: begin
                check_clk <= check_clk + 1;
                if (ready) begin
                    if ({1'b0, baddr} + 19'd1 == nb) ts <= T_DONE;
                    else begin baddr <= baddr + 18'd1; ts <= T_CHECK; end
                end
            end
            T_DONE: ts <= T_IDLE;
            default: ts <= T_IDLE;
        endcase
        if (rvalid && rdata != rexp) begin
            errors <= errors + 1;
            if (errors == 0) begin first_addr <= {11'd0, ra}; first_exp <= rexp; first_got <= rdata; end
        end
    end
    wire test_busy = ts != T_IDLE;

    // ------------------------------------------------------------ UART commands
    wire rx_v; wire [7:0] rx_d; wire tx_busy;
    reg  tx_go = 1'b0; reg [7:0] tx_d = 0;
    ns_uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (.clk(clk), .rx(uart_rx), .valid(rx_v), .data(rx_d));
    ns_uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (.clk(clk), .start(tx_go), .data(tx_d), .tx(uart_tx), .busy(tx_busy));

    localparam U_CMD = 3'd0, U_ARGS = 3'd1, U_RUN = 3'd2, U_WAIT = 3'd3, U_SEND = 3'd4, U_DLY = 3'd5;
    reg [2:0]  us = U_CMD;
    reg [2:0]  argn = 0;
    reg [55:0] args = 0;
    reg [7:0]  buf_b [0:31];
    reg [5:0]  nsend = 0, si = 0;
    reg [7:0]  chk = 0;
    reg        tx_wait = 1'b0;
    integer k;
    always @(posedge clk) begin
        tx_go <= 1'b0; go <= 1'b0;
        case (us)
            U_CMD: if (rx_v) begin
                if (rx_d == "Q") begin
                    buf_b[0] <= "q"; buf_b[1] <= {7'd0, ready | test_busy};
                    buf_b[2] <= refreshes[7:0]; buf_b[3] <= refreshes[15:8];
                    buf_b[4] <= refreshes[23:16]; buf_b[5] <= refreshes[31:24];
                    nsend <= 6'd6; si <= 0; chk <= 0; us <= U_SEND;
                end else if (rx_d == "T") begin argn <= 0; us <= U_ARGS; end
                else if (rx_d == "D") us <= U_DLY;
            end
            U_DLY: if (rx_v) begin
                rd_dly <= rx_d[1:0];
                buf_b[0] <= "d"; buf_b[1] <= {6'd0, rx_d[1:0]};
                nsend <= 6'd2; si <= 0; chk <= 0; us <= U_SEND;
            end
            U_ARGS: if (rx_v) begin
                args <= {rx_d, args[55:8]};
                argn <= argn + 3'd1;
                if (argn == 3'd6) us <= U_RUN;
            end
            U_RUN: begin
                seed <= args[31:0]; nb <= args[50:32]; go <= 1'b1; us <= U_WAIT;
            end
            U_WAIT: if (!go && ts == T_IDLE) begin
                buf_b[0] <= "T";
                for (k = 0; k < 4; k = k + 1) begin
                    buf_b[1 + k]  <= errors[8*k +: 8];
                    buf_b[5 + k]  <= first_addr[8*k +: 8];
                    buf_b[9 + k]  <= first_exp[8*k +: 8];
                    buf_b[13 + k] <= first_got[8*k +: 8];
                    buf_b[17 + k] <= fill_clk[8*k +: 8];
                    buf_b[21 + k] <= check_clk[8*k +: 8];
                    buf_b[25 + k] <= refreshes[8*k +: 8];
                end
                nsend <= 6'd29; si <= 0; chk <= 0; us <= U_SEND;
            end
            U_SEND: begin
                if (!tx_busy && !tx_go && !tx_wait) begin
                    if (si < nsend) begin
                        tx_d <= buf_b[si]; tx_go <= 1'b1; tx_wait <= 1'b1;
                        if (si != 0) chk <= chk + buf_b[si];
                        si <= si + 6'd1;
                    end else if (si == nsend) begin
                        tx_d <= chk; tx_go <= 1'b1; tx_wait <= 1'b1; si <= si + 6'd1;
                    end else us <= U_CMD;
                end
                if (tx_busy) tx_wait <= 1'b0;
            end
            default: us <= U_CMD;
        endcase
    end

    reg err_seen = 1'b0;
    always @(posedge clk) if (rvalid && rdata != rexp) err_seen <= 1'b1;
    reg [24:0] hb = 0;
    always @(posedge clk) hb <= hb + 25'd1;
    assign leds = ~{hb[24], 2'b00, err_seen, test_busy, ready};
endmodule
