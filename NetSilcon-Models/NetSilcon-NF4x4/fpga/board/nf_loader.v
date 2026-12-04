// =============================================================================
// NetSilcon-NF4x4 image loader: wiring + weights over UART, into the inactive bank
//
//   After the C3 header: 2,308 image bytes (see python/model/nf44.py), then the CRC-32
//   (zlib / IEEE 802.3) of the image, little endian. Bytes go straight into the
//   INACTIVE bank of the fabric. Only if the CRC matches does `swap` make it active;
//   on a CRC error or a timeout the running model is not touched.
//   status: 0 ok, 1 CRC error, 2 timeout.
// =============================================================================
module nf_loader #(parameter TIMEOUT = 27_000_000) (     // 1 s without a byte at 27 MHz
    input  wire        clk,
    input  wire        start,               // 1-clock pulse: C3 header received
    input  wire        rx_valid,
    input  wire [7:0]  rx_data,
    output reg         active = 1'b0,       // 1 while receiving (bytes belong to the loader)
    output reg         cfg_we = 1'b0,
    output reg  [3:0]  cfg_k = 4'd0,
    output reg  [63:0] cfg_d = 64'd0,
    output reg         glob_we = 1'b0,
    output reg  [31:0] glob_d = 32'd0,
    output reg         w_we = 1'b0,
    output reg  [3:0]  w_k = 4'd0,
    output reg  [5:0]  w_word = 6'd0,
    output reg  [31:0] w_d = 32'd0,
    output reg         done = 1'b0,         // 1-clock pulse at the end
    output reg         swap = 1'b0,         // 1-clock pulse with done when status = 0
    output reg  [1:0]  status = 2'd0,
    output reg  [31:0] image_crc = 32'd0
);
    localparam N_IMG = 12'd2308;

    function [31:0] crc32_byte(input [31:0] c, input [7:0] d);
        integer b;
        reg [31:0] x;
        begin
            x = c ^ {24'd0, d};
            for (b = 0; b < 8; b = b + 1)
                x = x[0] ? ((x >> 1) ^ 32'hEDB88320) : (x >> 1);
            crc32_byte = x;
        end
    endfunction

    reg [11:0] p = 12'd0;                  // byte index 0 .. 2311
    reg [31:0] crc = 32'hFFFFFFFF;
    reg [31:0] rx_crc = 32'd0;
    reg [63:0] sh = 64'd0;
    reg [1:0]  lane = 2'd0;
    reg [3:0]  k = 4'd0;
    reg [5:0]  word = 6'd0;
    reg [24:0] idle = 25'd0;
    reg        fin = 1'b0;

    always @(posedge clk) begin
        cfg_we <= 1'b0; glob_we <= 1'b0; w_we <= 1'b0; done <= 1'b0; swap <= 1'b0;
        if (start && !active) begin
            active <= 1'b1; p <= 12'd0; crc <= 32'hFFFFFFFF; lane <= 2'd0; k <= 4'd0; word <= 6'd0;
            idle <= 25'd0; fin <= 1'b0;
        end else if (fin) begin
            fin <= 1'b0; active <= 1'b0; done <= 1'b1;
            image_crc <= ~crc;
            if (rx_crc == ~crc) begin status <= 2'd0; swap <= 1'b1; end
            else status <= 2'd1;
        end else if (active) begin
            if (rx_valid) begin
                idle <= 25'd0;
                p <= p + 12'd1;
                if (p < N_IMG) crc <= crc32_byte(crc, rx_data);
                sh <= {rx_data, sh[63:8]};
                if (p < 12'd128) begin                              // block configuration words
                    if (p[2:0] == 3'd7) begin cfg_we <= 1'b1; cfg_k <= p[6:3]; cfg_d <= {rx_data, sh[63:8]}; end
                end else if (p < 12'd132) begin                     // global word
                    if (p == 12'd131) begin glob_we <= 1'b1; glob_d <= {rx_data, sh[63:40]}; end
                end else if (p < N_IMG) begin                       // weights: block, word, lane
                    lane <= lane + 2'd1;
                    if (lane == 2'd3) begin
                        w_we <= 1'b1; w_k <= k; w_word <= word; w_d <= {rx_data, sh[63:40]};
                        if (word == 6'd33) begin word <= 6'd0; k <= k + 4'd1; end
                        else word <= word + 6'd1;
                    end
                end else begin                                      // CRC-32, little endian
                    rx_crc <= {rx_data, rx_crc[31:8]};
                    if (p == N_IMG + 12'd3) fin <= 1'b1;
                end
            end else if (idle == TIMEOUT) begin
                active <= 1'b0; done <= 1'b1; status <= 2'd2;
            end else idle <= idle + 25'd1;
        end
    end
endmodule
