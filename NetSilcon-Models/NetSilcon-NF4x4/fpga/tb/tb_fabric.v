// =============================================================================
// tb_fabric : ONE fabric build runs 8 different networks, all bit-exact with Python
//
//   Follows gen/tb_plan.mem: run the built-in model (motor_fault) at power-up, then
//   upload images through the real loader (CRC-32, inactive bank, swap) and run each
//   network's golden vectors: irrigation, rover, deep8, wide32, skip, a corrupted upload
//   (must be refused, skip must keep running), rnn (recurrent sequence), clear + rnn
//   again, rnn3 (feedback from a later wave), clear + rnn3 again, motor_fault again. Prints per-step results, latency and a final RESULT.
//   +n=<count> limits the vectors per step (mutation tests).
// =============================================================================
`timescale 1ns/1ps
module tb_fabric;
    `include "tb_counts.vh"
    reg clk = 0;
    always #18.518 clk = ~clk;                      // 27 MHz

    reg         start = 0, clear = 0, ld_start = 0, rx_valid = 0;
    reg  [7:0]  rx_data = 0;
    reg  [127:0] x = 0;
    wire        busy, done, bank;
    wire [127:0] y;
    wire [15:0] lat;
    wire        ld_active, cfg_we, glob_we, w_we, ld_done, ld_swap;
    wire [3:0]  cfg_k, w_k; wire [63:0] cfg_d; wire [31:0] glob_d, w_d, ld_crc; wire [5:0] w_word; wire [1:0] ld_status;

    nf_loader #(.TIMEOUT(5000)) u_ld (.clk(clk), .start(ld_start), .rx_valid(rx_valid), .rx_data(rx_data),
        .active(ld_active), .cfg_we(cfg_we), .cfg_k(cfg_k), .cfg_d(cfg_d), .glob_we(glob_we), .glob_d(glob_d),
        .w_we(w_we), .w_k(w_k), .w_word(w_word), .w_d(w_d), .done(ld_done), .swap(ld_swap),
        .status(ld_status), .image_crc(ld_crc));
    nf_fabric dut (.clk(clk), .start(start), .x_in(x), .busy(busy), .done(done), .y_out(y), .latency(lat),
        .clear(clear), .cfg_we(cfg_we), .cfg_k(cfg_k), .cfg_d(cfg_d), .glob_we(glob_we), .glob_d(glob_d),
        .w_we(w_we), .w_k(w_k), .w_word(w_word), .w_d(w_d), .swap(ld_swap), .bank(bank));

    reg [7:0]   img  [0:N_IMG_BYTES-1];
    reg [255:0] vec  [0:N_VEC-1];
    reg [39:0]  plan [0:N_PLAN-1];
    integer s, i, a, b, errors = 0, total = 0, step_err, lat_min = 99999, lat_max = 0, nmax = 1 << 30, uploads = 0;
    reg [1:0] got_status; reg got_swap;

    task upload(input integer idx, input integer corrupt);
        begin
            @(negedge clk); ld_start = 1; @(negedge clk); ld_start = 0;
            got_swap = 0;
            for (i = 0; i < IMG_STRIDE; i = i + 1) begin
                rx_data = img[idx * IMG_STRIDE + i];
                if (corrupt && i == IMG_STRIDE - 1) rx_data = rx_data ^ 8'h01;
                rx_valid = 1; @(negedge clk); rx_valid = 0; @(negedge clk);
            end
            while (!ld_done) begin @(negedge clk); end
            got_status = ld_status; got_swap = ld_swap;
            @(negedge clk);
        end
    endtask

    initial begin
        $readmemh("tb_images.mem", img);
        $readmemh("tb_vec.mem", vec);
        $readmemh("tb_plan.mem", plan);
        if ($value$plusargs("n=%d", nmax)) ;
        repeat (3) @(negedge clk);
        for (s = 0; s < N_PLAN; s = s + 1) begin
            a = plan[s][31:16]; b = plan[s][15:0];
            case (plan[s][39:32])
                8'd1, 8'd4: begin
                    upload(a, plan[s][39:32] == 8'd4);
                    uploads = uploads + 1;
                    if (plan[s][39:32] == 8'd1 && (got_status !== 2'd0 || !got_swap)) begin
                        errors = errors + 1; $display("UPLOAD FAIL image %0d status %0d", a, got_status);
                    end
                    if (plan[s][39:32] == 8'd4 && (got_status !== 2'd1 || got_swap)) begin
                        errors = errors + 1; $display("CORRUPT UPLOAD NOT REFUSED image %0d status %0d", a, got_status);
                    end
                    $display("step %0d: upload image %0d%s -> status %0d, crc %h, active bank %0d", s, a,
                             plan[s][39:32] == 8'd4 ? " (wrong CRC)" : "", got_status, ld_crc, bank);
                end
                8'd2: begin
                    step_err = 0;
                    for (i = a; i < a + b && i < a + nmax; i = i + 1) begin
                        @(negedge clk); x = vec[i][127:0]; start = 1; @(negedge clk); start = 0;
                        while (!done) @(negedge clk);
                        if (lat < lat_min) lat_min = lat;
                        if (lat > lat_max) lat_max = lat;
                        total = total + 1;
                        if (y !== vec[i][255:128]) begin
                            step_err = step_err + 1; errors = errors + 1;
                            if (step_err < 3) $display("MISMATCH vector %0d\n  got %h\n  exp %h", i, y, vec[i][255:128]);
                        end
                    end
                    $display("step %0d: %0d vectors, %0d mismatches, latency %0d clocks", s,
                             (b < nmax) ? b : nmax, step_err, lat);
                end
                8'd3: begin @(negedge clk); clear = 1; @(negedge clk); clear = 0; $display("step %0d: clear state", s); end
            endcase
        end
        $display("RESULT fabric uploads=%0d vectors=%0d mismatches=%0d latency=%0d..%0d clocks %s",
                 uploads, total, errors, lat_min, lat_max, errors == 0 ? "PASS" : "FAIL");
        $finish;
    end
endmodule
