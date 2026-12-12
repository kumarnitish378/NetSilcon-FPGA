// =============================================================================
// NetSilcon-RV96 : the system. A PicoRV32 (RV32I, no multiplier: the CPU only
// controls) + the 96-lane NPU + a UART, on one simple bus.
//
//   0x0000_0000  RAM 16 KB (firmware, data, stack), 4 byte-wide block RAMs
//   0x1000_0000  NPU registers   +0x00 W_BASE  +0x04 N_IN   +0x08 X_ADDR  +0x0C Y_ADDR
//                                +0x10 N_OUT   +0x14 CTRL (shift[4:0], relu[8])
//                                +0x18 write: start, read: busy   +0x1C clock counter
//                                +0x20 read: argmax of the last tile {value[15:8], index[6:0]}
//   0x1100_0000  act RAM, one byte per 32-bit word (2048 words)     (only while idle)
//   0x1200_0000  weight RAM write, word index {bank[4:0], addr[8:0]}
//   0x1300_0000  SDRAM port (8 MB): burst buffers and the weight copy engine, see rv96_sdport.v
//   NPU CTRL bits: shift[4:0], relu[8], keep[9] (add to the previous sums), no_drain[10]
//   0x2000_0000  UART  +0x0 read: {valid, byte}, reading pops it (64-byte FIFO)  +0x4 write: send byte
//                      +0x8 read: {overruns[15:0], rx valid, tx busy}   +0xC LEDs
//
// Every bus access takes 2 clocks (block RAM latency); no wait states beyond that.
// =============================================================================
module rv96_soc #(
    parameter CLKS_PER_BIT = 234,                 // 27 MHz / 115200
    parameter FW = "fw",                          // fw_b0.mem .. fw_b3.mem
    parameter SD_INIT = 5400,                     // SDRAM power-up wait, clocks (200 us)
    parameter SD_RD_DLY = 2'd0                    // SDRAM read capture delay: board 0, model 1
) (
    input  wire       clk,
    input  wire       resetn,
    input  wire       uart_rx,
    output wire       uart_tx,
    output reg  [5:0] leds = 6'd0,
    output wire       npu_busy,
    // SDRAM (inside the GW2AR-18 package)
    output wire        sd_clk, sd_cke, sd_cs_n, sd_ras_n, sd_cas_n, sd_we_n,
    output wire [10:0] sd_addr,
    output wire [1:0]  sd_ba,
    output wire [3:0]  sd_dqm,
    inout  wire [31:0] sd_dq
);
    // ------------------------------------------------------------ CPU
    wire        mem_valid, mem_instr;
    reg         mem_ready = 1'b0;
    wire [31:0] mem_addr, mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;
    picorv32 #(
        .ENABLE_COUNTERS(0), .ENABLE_COUNTERS64(0), .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1), .LATCHED_MEM_RDATA(0), .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0), .TWO_CYCLE_COMPARE(0), .TWO_CYCLE_ALU(0),
        .COMPRESSED_ISA(0), .CATCH_MISALIGN(0), .CATCH_ILLINSN(0),
        .ENABLE_PCPI(0), .ENABLE_MUL(0), .ENABLE_FAST_MUL(0), .ENABLE_DIV(0),   // RV32I: the RV32IM build gave wrong results on the board (12 Dec 2026), multiply / divide in software
        .ENABLE_IRQ(0), .ENABLE_TRACE(0),
        .PROGADDR_RESET(32'h0), .STACKADDR(32'h8000)
    ) cpu (
        .clk(clk), .resetn(resetn), .trap(),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata),
        .mem_la_read(), .mem_la_write(), .mem_la_addr(), .mem_la_wdata(), .mem_la_wstrb(),
        .pcpi_valid(), .pcpi_insn(), .pcpi_rs1(), .pcpi_rs2(),
        .pcpi_wr(1'b0), .pcpi_rd(32'd0), .pcpi_wait(1'b0), .pcpi_ready(1'b0),
        .irq(32'd0), .eoi(), .trace_valid(), .trace_data());

    wire req   = mem_valid && !mem_ready;
    wire wr    = |mem_wstrb;
    wire s_ram = mem_addr[31:28] == 4'h0;
    wire s_npu = mem_addr[31:24] == 8'h10;
    wire s_act = mem_addr[31:24] == 8'h11;
    wire s_wgt = mem_addr[31:24] == 8'h12;
    wire s_sdr = mem_addr[31:24] == 8'h13;
    wire s_io  = mem_addr[31:28] == 4'h2;

    // ------------------------------------------------------------ RAM: 4 x 8192 x 8 (32 KB)
    wire [31:0] ram_q;
    genvar g;
    generate for (g = 0; g < 4; g = g + 1) begin : ram
        localparam [7:0] D = 48 + g;
        rv96_ram8 #(.INIT({FW, "_b", D, ".mem"})) u (.clk(clk),
            .we(req && s_ram && mem_wstrb[g]), .addr(mem_addr[14:2]),
            .wdata(mem_wdata[g*8 +: 8]), .rdata(ram_q[g*8 +: 8]));
    end endgenerate

    // ------------------------------------------------------------ NPU
    wire        dma_we; wire [4:0] dma_bank; wire [8:0] dma_addr; wire [31:0] dma_wdata, sdp_q;  // copy engine
    reg  [8:0]  r_wb = 0; reg [9:0] r_ni = 0; reg [10:0] r_xa = 0, r_ya = 0;
    reg  [6:0]  r_no = 0; reg [4:0] r_sh = 0; reg r_rl = 0, r_kp = 0, r_nd = 0;
    reg  [31:0] clocks = 0;
    always @(posedge clk) clocks <= clocks + 32'd1;
    wire        busy;
    wire [7:0]  act_q;
    wire [6:0]  amax_idx; wire [7:0] amax_val;
    wire        npu_start = req && wr && s_npu && mem_addr[5:2] == 4'd6;
    assign npu_busy = busy;
    rv96_npu npu (.clk(clk), .start(npu_start), .w_base(r_wb), .n_in(r_ni), .x_addr(r_xa),
        .y_addr(r_ya), .n_out(r_no), .shift(r_sh), .relu(r_rl), .keep(r_kp), .no_drain(r_nd), .busy(busy), .amax_idx(amax_idx), .amax_val(amax_val),
        .c_act_we(req && wr && s_act), .c_act_addr(mem_addr[12:2]), .c_act_wdata(mem_wdata[7:0]),
        .act_q(act_q),
        .c_w_we(dma_we || (req && wr && s_wgt)), .c_w_bank(dma_we ? dma_bank : mem_addr[15:11]),
        .c_w_addr(dma_we ? dma_addr : mem_addr[10:2]), .c_w_wdata(dma_we ? dma_wdata : mem_wdata));

    // ------------------------------------------------------------ SDRAM port + weight copy engine
    rv96_sdport #(.INIT_CLOCKS(SD_INIT), .RD_DLY(SD_RD_DLY)) sdp (.clk(clk), .resetn(resetn),
        .c_we(req && wr && s_sdr), .c_sel(req && s_sdr), .c_addr(mem_addr[5:0]), .c_wdata(mem_wdata),
        .c_rdata(sdp_q), .w_we(dma_we), .w_bank(dma_bank), .w_addr(dma_addr), .w_wdata(dma_wdata),
        .sd_clk(sd_clk), .sd_cke(sd_cke), .sd_cs_n(sd_cs_n), .sd_ras_n(sd_ras_n), .sd_cas_n(sd_cas_n),
        .sd_we_n(sd_we_n), .sd_addr(sd_addr), .sd_ba(sd_ba), .sd_dqm(sd_dqm), .sd_dq(sd_dq));

    // ------------------------------------------------------------ UART
    wire       rx_v; wire [7:0] rx_d; wire tx_busy;
    // 64-byte receive FIFO: the firmware may be busy for a while between two reads
    reg  [7:0] fifo [0:63];
    reg  [5:0] f_wp = 0, f_rp = 0;
    reg  [6:0] f_n = 0;
    reg [15:0] overruns = 0;
    wire       rx_full = f_n != 0;                    // "a byte is waiting"
    wire [7:0] rx_hold = fifo[f_rp];
    wire       tx_go  = req && wr && s_io && mem_addr[3:2] == 2'd1;
    wire       rx_pop = req && !wr && s_io && mem_addr[3:2] == 2'd0 && rx_full;
    wire       f_push = rx_v && f_n != 7'd64;
    ns_uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (.clk(clk), .rx(uart_rx), .valid(rx_v), .data(rx_d));
    ns_uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (.clk(clk), .start(tx_go), .data(mem_wdata[7:0]),
                                                    .tx(uart_tx), .busy(tx_busy));
    always @(posedge clk) begin
        if (f_push) begin fifo[f_wp] <= rx_d; f_wp <= f_wp + 6'd1; end
        if (rx_v && f_n == 7'd64) overruns <= overruns + 16'd1;
        if (rx_pop) f_rp <= f_rp + 6'd1;
        f_n <= f_n + {6'd0, f_push} - {6'd0, rx_pop};
    end

    // ------------------------------------------------------------ bus
    reg [2:0] sel = 0;     // which source drives the read data in the ready clock
    reg [31:0] q_reg = 0;
    always @(posedge clk) begin
        mem_ready <= 1'b0;
        if (!resetn) begin
            sel <= 0;
        end else if (req) begin
            mem_ready <= 1'b1;
            sel <= s_ram ? 3'd0 : s_act ? 3'd1 : s_sdr ? 3'd3 : 3'd2;
            if (s_npu && wr && !mem_addr[5])
                case (mem_addr[4:2])
                    3'd0: r_wb <= mem_wdata[8:0];
                    3'd1: r_ni <= mem_wdata[9:0];
                    3'd2: r_xa <= mem_wdata[10:0];
                    3'd3: r_ya <= mem_wdata[10:0];
                    3'd4: r_no <= mem_wdata[6:0];
                    3'd5: begin r_sh <= mem_wdata[4:0]; r_rl <= mem_wdata[8]; r_kp <= mem_wdata[9]; r_nd <= mem_wdata[10]; end
                    default: ;
                endcase
            if (s_io && wr && mem_addr[3:2] == 2'd3) leds <= mem_wdata[5:0];
            q_reg <= s_npu ? (mem_addr[5:2] == 4'd6 ? {31'd0, busy} :
                              mem_addr[5:2] == 4'd7 ? clocks :
                              mem_addr[5:2] == 4'd8 ? {16'd0, amax_val, 1'b0, amax_idx} : 32'd0) :
                     s_io  ? (mem_addr[3:2] == 2'd0 ? {23'd0, rx_full, rx_hold} :
                              mem_addr[3:2] == 2'd2 ? {overruns, 14'd0, rx_full, tx_busy} : 32'd0) :
                     32'd0;
        end
    end
    always @(*)
        case (sel)
            3'd0:    mem_rdata = ram_q;
            3'd1:    mem_rdata = {24'd0, act_q};
            3'd3:    mem_rdata = sdp_q;
            default: mem_rdata = q_reg;
        endcase
endmodule

// 8192 x 8 RAM with initial contents (one byte lane of the firmware)
module rv96_ram8 #(parameter INIT = "fw_b0.mem") (
    input  wire        clk,
    input  wire        we,
    input  wire [12:0] addr,
    input  wire [7:0]  wdata,
    output reg  [7:0]  rdata
);
    (* syn_ramstyle = "block_ram" *) reg [7:0] m [0:8191] /* synthesis syn_ramstyle = "block_ram" */;
    initial $readmemh(INIT, m);
    always @(posedge clk) begin
        if (we) m[addr] <= wdata;
        rdata <= m[addr];
    end
endmodule
