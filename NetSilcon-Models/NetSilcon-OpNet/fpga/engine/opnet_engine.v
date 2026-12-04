// NetSilcon-OpNet loadable equation engine (core).
// Fixed hardware that runs ANY short-constant equation as a program from program RAM.
// Instruction format and arithmetic: python/engine_compile.py (the bit-exact reference emulator).
//
//   program RAM : 4 slots x 256 instructions x 96 bits (block RAM)
//   value RAM   : 256 x 18 bit, two copies (two operands read per instruction)
//   datapath    : two shift-and-add operand units, one multiplier, min/max/add, clamp, accumulator
//   6 clocks per instruction: fetch, wait, decode/read, wait, operands, result+write
module opnet_engine (
    input  wire        clk,
    // program upload port
    input  wire        pw_we,
    input  wire [9:0]  pw_addr,
    input  wire [95:0] pw_data,
    // input values: written while idle (address 0..15, signed 8 bit)
    input  wire        in_we,
    input  wire [3:0]  in_addr,
    input  wire signed [7:0] in_data,
    // run
    input  wire        start,
    input  wire [1:0]  slot,
    output reg         busy = 1'b0,
    output reg         done = 1'b0,          // one-clock pulse
    output reg  signed [7:0] y0 = 0, y1 = 0, y2 = 0, y3 = 0,
    output reg  [15:0] cycles = 16'd0
);
    localparam F = 10, G = 14;
    localparam signed [47:0] LIM = 48'sd4096;

    // ---------------- memories
    reg [95:0] prog [0:1023];
    reg [95:0] prog_q;
    reg [9:0]  prog_ra = 10'd0;
    always @(posedge clk) begin
        if (pw_we) prog[pw_addr] <= pw_data;
        prog_q <= prog[prog_ra];
    end

    reg signed [17:0] va [0:255];
    reg signed [17:0] vb [0:255];
    reg signed [17:0] va_q, vb_q;
    reg [7:0] ra_a = 8'd0, ra_b = 8'd0;
    reg        v_we_r = 1'b0;
    reg [7:0]  v_wa_r = 8'd0;
    reg signed [17:0] v_wd_r = 18'sd0;
    wire        v_we = v_we_r | in_we;
    wire [7:0]  v_wa = in_we ? {4'd0, in_addr} : v_wa_r;
    wire signed [17:0] v_wd = in_we ? {{10{in_data[7]}}, in_data} : v_wd_r;
    always @(posedge clk) begin
        if (v_we) begin va[v_wa] <= v_wd; vb[v_wa] <= v_wd; end
        va_q <= va[ra_a];
        vb_q <= vb[ra_b];
    end

    // ---------------- instruction fields
    reg [95:0] ir = 96'd0;
    wire [2:0]  op  = ir[95:93];
    wire [7:0]  dst = ir[92:85];
    wire [40:0] oa  = ir[84:44];
    wire [40:0] ob  = ir[43:3];

    // ---------------- operand unit: u = ((sg1*(x<<p1) + sg2*(x<<p2) + 2^(G-1)) >>> G) + C, or C
    function signed [47:0] operand_f(input [40:0] o, input signed [17:0] xv);
        reg signed [47:0] x, t1, t2, s;
        reg signed [47:0] c;
        begin
            x  = {{30{xv[17]}}, xv};
            c  = {{30{o[17]}}, o[17:0]};
            t1 = (o[31:30] == 2'b00) ? 48'sd0 : (o[31:30] == 2'b11) ? -(x <<< o[29:25]) : (x <<< o[29:25]);
            t2 = (o[24:23] == 2'b00) ? 48'sd0 : (o[24:23] == 2'b11) ? -(x <<< o[22:18]) : (x <<< o[22:18]);
            s  = t1 + t2 + 48'sd8192;
            operand_f = o[32] ? c : ((s >>> G) + c);
        end
    endfunction

    reg signed [23:0] u = 0, v = 0;                                // the compiler proves operands fit 24 bits
    reg signed [39:0] acc = 0;
    wire signed [47:0] prod  = u * v;                              // one 24 x 24 multiplier
    wire signed [47:0] r_mul = (prod + 48'sd512) >>> F;
    wire signed [47:0] u48 = u, v48 = v;
    wire signed [47:0] r_raw = (op == 3'd0) ? (u48 + v48) : (op == 3'd1) ? r_mul : (op == 3'd2) ? ((u < v) ? u48 : v48) : ((u > v) ? u48 : v48);
    wire signed [47:0] r_cl  = (r_raw > LIM) ? LIM : (r_raw < -LIM) ? -LIM : r_raw;
    wire signed [47:0] acc48 = acc;
    wire signed [47:0] q_raw = ((acc48 <<< 7) - acc48 + 48'sd512) >>> F;    // acc * 127
    wire signed [7:0]  q_cl  = (q_raw > 48'sd127) ? 8'sd127 : (q_raw < -48'sd127) ? -8'sd127 : q_raw[7:0];

    wire signed [47:0] op_a = operand_f(oa, va_q);
    wire signed [47:0] op_b = operand_f(ob, vb_q);

    // ---------------- sequencer
    localparam S_IDLE = 3'd0, S_FETCH = 3'd1, S_WAITF = 3'd2, S_DEC = 3'd3, S_READ = 3'd4, S_OPS = 3'd5, S_EXE = 3'd6;
    reg [2:0] st = S_IDLE;
    reg [7:0] pc = 8'd0;
    reg [1:0] cur = 2'd0;

    always @(posedge clk) begin
        done <= 1'b0;
        v_we_r <= 1'b0;
        if (busy) cycles <= cycles + 1'b1;
        case (st)
            S_IDLE: if (start) begin busy <= 1'b1; cycles <= 16'd0; cur <= slot; pc <= 8'd0; st <= S_FETCH; end
            S_FETCH: begin prog_ra <= {cur, pc}; st <= S_WAITF; end
            S_WAITF: st <= S_DEC;
            S_DEC: begin
                ir <= prog_q;
                ra_a <= prog_q[84:77];
                ra_b <= prog_q[43:36];
                st <= S_READ;
            end
            S_READ: begin
                if (op == 3'd7) begin busy <= 1'b0; done <= 1'b1; st <= S_IDLE; end
                else st <= S_OPS;
            end
            S_OPS: begin u <= op_a[23:0]; v <= op_b[23:0]; st <= S_EXE; end
            S_EXE: begin
                case (op)
                    3'd0, 3'd1, 3'd2, 3'd3: begin v_we_r <= 1'b1; v_wa_r <= dst; v_wd_r <= r_cl[17:0]; end
                    3'd4: acc <= {{16{u[23]}}, u};
                    3'd5: acc <= acc + {{16{u[23]}}, u};
                    3'd6: case (dst[1:0]) 2'd0: y0 <= q_cl; 2'd1: y1 <= q_cl; 2'd2: y2 <= q_cl; default: y3 <= q_cl; endcase
                    default: ;
                endcase
                pc <= pc + 1'b1;
                if (pc == 8'd255) begin busy <= 1'b0; done <= 1'b1; st <= S_IDLE; end
                else st <= S_FETCH;
            end
            default: st <= S_IDLE;
        endcase
    end
endmodule
