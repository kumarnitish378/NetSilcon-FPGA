// =============================================================================
// NetSilcon-6x4-8IO on Sipeed Tang Nano 20K : on-board self-test
//
// At power-up (and every time button S1 is pressed) the FPGA streams all golden
// test vectors through the network (one every 4 clocks), compares all 8 outputs
// AND the class decision with the Python int8 model and reports the result:
//
//   LED0  blinking  : design is alive (heartbeat)
//   LED1  on        : test running
//   LED2  on        : PASS  (every output and every class matched)
//   LED3  on        : FAIL
//   LED4  on        : class of the last vector is odd (just shows the class output moves)
//   LED5  on        : test finished
//   UART  115200 8N1 (BL616 USB serial):
//         "NetSilcon-6x4-8IO: PASS err=0x0000 n=0x240 i=... y=... e=... c=./."
//         (n = vectors checked; i, y, e, c = first mismatch: index, outputs, expected, class/expected)
// =============================================================================
module tangnano20k_selftest (
    input  wire       clk,        // 27 MHz, pin 4
    input  wire       btn_s1,     // S1, pin 88, high when pressed
    output wire [5:0] leds,       // pins 15..20, active low
    output wire       uart_tx     // pin 69 -> BL616 USB-UART
);
    `include "num_vectors.vh"
    localparam GAP = 4;                               // clocks between vectors (L1 has 4 phases)

    reg [63:0] rom_in  [0:NUM_VECTORS-1];
    reg [63:0] rom_out [0:NUM_VECTORS-1];
    reg [3:0]  rom_cls [0:NUM_VECTORS-1];
    initial begin
        $readmemh("test_in.mem",  rom_in);
        $readmemh("test_out.mem", rom_out);
        $readmemh("test_cls.mem", rom_cls);
    end

    // ---------------------------------------------------------------- start: power-up or S1
    reg [2:0]  btn_sync = 0;
    reg [19:0] por = 0;                               // ~39 ms power-on delay
    reg        start = 0;
    always @(posedge clk) begin
        btn_sync <= {btn_sync[1:0], btn_s1};
        start    <= 1'b0;
        if (!por[19]) begin
            por <= por + 1'b1;
            if (por == 20'h7FFFF) start <= 1'b1;
        end else if (btn_sync[2:1] == 2'b01)
            start <= 1'b1;
    end

    reg [24:0] hb = 0;                                // heartbeat counter (also the diagnostic write address)
    always @(posedge clk) hb <= hb + 1'b1;

    // ---------------------------------------------------------------- feeder
    reg        running = 0, done = 0;
    reg [1:0]  phase = 0;
    reg [9:0]  idx = 0, got = 0;
    reg [63:0] vin_q = 0;
    reg        in_valid = 0;
    reg [15:0] errors = 0;
    reg [2:0]  last_cls = 0;
    reg [63:0] f_x = 0;                              // first input fed (diagnostic)
    reg        f_x_set = 0;
    wire [63:0] x_net;

    wire        out_valid;
    wire [63:0] y_out;
    wire [2:0]  cls;

    // SEQ = 1: one vector at a time, input held steady until the answer is back (like the UART top)
    // SEQ = 0: back-to-back at full rate, one vector every GAP clocks (needs the layer input latch)
    localparam SEQ = 0;
    reg [63:0] x_hold = 0;
    reg        wait_out = 0;
    always @(posedge clk) begin
        vin_q    <= rom_in[idx];                      // block-RAM read, 1 clock latency
        in_valid <= 1'b0;
        if (start) begin
            running <= 1'b1; done <= 1'b0; phase <= 0; idx <= 0; wait_out <= 1'b0;
        end else if (running && idx < NUM_VECTORS && !wait_out) begin
            phase <= phase + 1'b1;
            if (SEQ && phase == 2'd1) x_hold <= vin_q;   // rom_in[idx] has settled
            if (phase == GAP - 1) begin
                in_valid <= 1'b1;
                idx      <= idx + 1'b1;
                if (SEQ) wait_out <= 1'b1;
            end
        end
        if (out_valid) wait_out <= 1'b0;
        if (running && got == NUM_VECTORS) begin
            running <= 1'b0; done <= 1'b1;
        end
        if (start) f_x_set <= 1'b0;
        else if (in_valid && !f_x_set) begin f_x <= x_net; f_x_set <= 1'b1; end
    end
    assign x_net = SEQ ? x_hold : vin_q;

    netsilcon_top #(.FAST(0)) nn (
        .clk(clk), .in_valid(in_valid), .x_in(x_net),
        .out_valid(out_valid), .y_out(y_out), .cls(cls),
        .param_we(btn_sync[2] & ~por[19]), .param_addr(hb[7:0]), .param_data(hb[23:8]));
    // ^ never written in practice (S1 held during the first 39 ms after power-up), but synthesis
    //   cannot prove it, so the weights stay registers as in the UART design (Gowin bug hunt)

    // ---------------------------------------------------------------- checker
    reg [63:0] exp_q = 0;
    reg [3:0]  exp_c = 0;
    reg [9:0]  f_i = 0;                              // first mismatch, reported over UART
    reg [63:0] f_y = 0, f_e = 0;
    reg [2:0]  f_c = 0, f_ec = 0;
    always @(posedge clk) begin
        exp_q <= rom_out[got];
        exp_c <= rom_cls[got];
        if (start) begin
            got <= 0; errors <= 0;
        end else if (out_valid && got < NUM_VECTORS) begin
            if (y_out !== exp_q || cls !== exp_c[2:0]) begin
                errors <= errors + 1'b1;
                if (errors == 0) begin f_i <= got; f_y <= y_out; f_e <= exp_q; f_c <= cls; f_ec <= exp_c[2:0]; end
            end
            last_cls <= cls;
            got <= got + 1'b1;
        end
    end

    // ---------------------------------------------------------------- report over UART
    reg  done_d = 0;
    reg  msg_go = 0;
    always @(posedge clk) begin done_d <= done; msg_go <= done & ~done_d; end

    function [7:0] hexc(input [3:0] n);
        hexc = (n < 10) ? 8'h30 + n : 8'h41 + n - 10;
    endfunction

    wire pass = (errors == 0) && (got == NUM_VECTORS);
    reg [6:0] ci = 0;
    reg [7:0] ch;
    always @* begin
        case (ci)
            0: ch="N";
            1: ch="e";
            2: ch="t";
            3: ch="S";
            4: ch="i";
            5: ch="l";
            6: ch="c";
            7: ch="o";
            8: ch="n";
            9: ch="-";
            10: ch="6";
            11: ch="x";
            12: ch="4";
            13: ch="-";
            14: ch="8";
            15: ch="I";
            16: ch="O";
            17: ch=":";
            18: ch=" ";
            19: ch=pass ? "P" : "F";
            20: ch="A";
            21: ch=pass ? "S" : "I";
            22: ch=pass ? "S" : "L";
            23: ch=" ";
            24: ch="e";
            25: ch="r";
            26: ch="r";
            27: ch="=";
            28: ch="0";
            29: ch="x";
            30: ch=hexc(errors[15:12]);
            31: ch=hexc(errors[11:8]);
            32: ch=hexc(errors[7:4]);
            33: ch=hexc(errors[3:0]);
            34: ch=" ";
            35: ch="n";
            36: ch="=";
            37: ch="0";
            38: ch="x";
            39: ch=hexc({2'b00, got[9:8]});
            40: ch=hexc(got[7:4]);
            41: ch=hexc(got[3:0]);
            42: ch=" ";
            43: ch="i";
            44: ch="=";
            45: ch="0";
            46: ch="x";
            47: ch=hexc({2'b00, f_i[9:8]});
            48: ch=hexc(f_i[7:4]);
            49: ch=hexc(f_i[3:0]);
            50: ch=" ";
            51: ch="y";
            52: ch="=";
            53: ch=hexc(f_y[63:60]);
            54: ch=hexc(f_y[59:56]);
            55: ch=hexc(f_y[55:52]);
            56: ch=hexc(f_y[51:48]);
            57: ch=hexc(f_y[47:44]);
            58: ch=hexc(f_y[43:40]);
            59: ch=hexc(f_y[39:36]);
            60: ch=hexc(f_y[35:32]);
            61: ch=hexc(f_y[31:28]);
            62: ch=hexc(f_y[27:24]);
            63: ch=hexc(f_y[23:20]);
            64: ch=hexc(f_y[19:16]);
            65: ch=hexc(f_y[15:12]);
            66: ch=hexc(f_y[11:8]);
            67: ch=hexc(f_y[7:4]);
            68: ch=hexc(f_y[3:0]);
            69: ch=" ";
            70: ch="e";
            71: ch="=";
            72: ch=hexc(f_e[63:60]);
            73: ch=hexc(f_e[59:56]);
            74: ch=hexc(f_e[55:52]);
            75: ch=hexc(f_e[51:48]);
            76: ch=hexc(f_e[47:44]);
            77: ch=hexc(f_e[43:40]);
            78: ch=hexc(f_e[39:36]);
            79: ch=hexc(f_e[35:32]);
            80: ch=hexc(f_e[31:28]);
            81: ch=hexc(f_e[27:24]);
            82: ch=hexc(f_e[23:20]);
            83: ch=hexc(f_e[19:16]);
            84: ch=hexc(f_e[15:12]);
            85: ch=hexc(f_e[11:8]);
            86: ch=hexc(f_e[7:4]);
            87: ch=hexc(f_e[3:0]);
            88: ch=" ";
            89: ch="c";
            90: ch="=";
            91: ch=hexc({1'b0, f_c});
            92: ch="/";
            93: ch=hexc({1'b0, f_ec});
            94: ch=" ";
            95: ch="x";
            96: ch="=";
            97: ch=hexc(f_x[63:60]);
            98: ch=hexc(f_x[59:56]);
            99: ch=hexc(f_x[55:52]);
            100: ch=hexc(f_x[51:48]);
            101: ch=hexc(f_x[47:44]);
            102: ch=hexc(f_x[43:40]);
            103: ch=hexc(f_x[39:36]);
            104: ch=hexc(f_x[35:32]);
            105: ch=hexc(f_x[31:28]);
            106: ch=hexc(f_x[27:24]);
            107: ch=hexc(f_x[23:20]);
            108: ch=hexc(f_x[19:16]);
            109: ch=hexc(f_x[15:12]);
            110: ch=hexc(f_x[11:8]);
            111: ch=hexc(f_x[7:4]);
            112: ch=hexc(f_x[3:0]);
            113: ch=8'h0D;
            114: ch=8'h0A;
            default: ch=8'h00;
        endcase
    end

    reg  sending = 0, tx_start = 0;
    wire tx_busy;
    always @(posedge clk) begin
        tx_start <= 1'b0;
        if (msg_go) begin sending <= 1'b1; ci <= 0; end
        else if (sending && !tx_busy && !tx_start) begin
            if (ci == 115) sending <= 1'b0;
            else begin tx_start <= 1'b1; ci <= ci + 1'b1; end
        end
    end
    reg [7:0] tx_byte = 0;
    always @(posedge clk) if (sending && !tx_busy && !tx_start && ci < 115) tx_byte <= ch;

    uart_tx #(.CLKS_PER_BIT(234)) u_tx (
        .clk(clk), .start(tx_start), .data(tx_byte), .tx(uart_tx), .busy(tx_busy));

    // ---------------------------------------------------------------- LEDs (active low)
    assign leds = ~{done, last_cls[0], done & ~pass, done & pass, running, hb[24]};
endmodule

// -----------------------------------------------------------------------------
// Minimal UART transmitter, 8N1
// -----------------------------------------------------------------------------
module uart_tx #(parameter CLKS_PER_BIT = 234) (
    input  wire       clk,
    input  wire       start,
    input  wire [7:0] data,
    output reg        tx = 1'b1,
    output wire       busy
);
    reg [9:0]  sh  = 10'h3FF;
    reg [3:0]  bit_n = 0;
    reg [15:0] cnt = 0;
    reg        act = 0;
    assign busy = act | start;
    always @(posedge clk) begin
        if (!act) begin
            tx <= 1'b1;
            if (start) begin sh <= {1'b1, data, 1'b0}; act <= 1'b1; bit_n <= 0; cnt <= 0; end
        end else begin
            tx <= sh[0];
            if (cnt == CLKS_PER_BIT - 1) begin
                cnt <= 0; sh <= {1'b1, sh[9:1]}; bit_n <= bit_n + 1'b1;
                if (bit_n == 9) act <= 1'b0;
            end else cnt <= cnt + 1'b1;
        end
    end
endmodule
