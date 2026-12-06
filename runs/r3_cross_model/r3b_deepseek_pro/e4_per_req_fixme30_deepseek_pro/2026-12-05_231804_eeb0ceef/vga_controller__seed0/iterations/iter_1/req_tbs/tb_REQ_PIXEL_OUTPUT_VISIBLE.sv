module tb_REQ_PIXEL_OUTPUT_VISIBLE;

    // DUT signals
    reg        reset_n;
    reg        clk_50;
    reg  [8:0] SW;
    reg  [2:0] pixel;
    reg  [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire       VGA_VS;
    wire       VGA_HS;
    wire [10:0] read_addr;

    // DUT instantiation
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .SW        (SW),
        .pixel     (pixel),
        .read_data (read_data),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Expected state variables
    reg        exp_clk_25;
    reg [9:0]  exp_hc;
    reg [9:0]  exp_vc;
    reg        exp_vsenable;
    reg        exp_vidon;
    reg [11:0] exp_vid_data;
    reg [3:0]  exp_VGA_R;
    reg [3:0]  exp_VGA_G;
    reg [3:0]  exp_VGA_B;

    // VGA timing constants (640x480 @ 60Hz)
    localparam H_VISIBLE_END = 639;
    localparam H_FRONT_END   = 655;
    localparam H_SYNC_END    = 751;
    localparam H_TOTAL       = 799;

    localparam V_VISIBLE_END = 479;
    localparam V_FRONT_END   = 489;
    localparam V_SYNC_END    = 491;
    localparam V_TOTAL       = 524;

    // Test pattern area: hc < 480 && vc < 400
    localparam PATTERN_H_MAX = 479;
    localparam PATTERN_V_MAX = 399;

    // Task to apply reset
    task apply_reset;
        begin
            reset_n = 1'b0;
            SW = 9'h0;
            pixel = 3'h0;
            read_data = 3'h0;
            @(posedge clk_50);
            @(posedge clk_50);
            reset_n = 1'b1;
            @(posedge clk_50);
        end
    endtask

    // Task to update expected internal state
    task update_expected_state;
        reg [9:0] next_hc;
        reg [9:0] next_vc;
        reg       next_vsenable;
        reg       next_vidon;
        reg [11:0] next_vid_data;
        reg [3:0] next_VGA_R;
        reg [3:0] next_VGA_G;
        reg [3:0] next_VGA_B;
        begin
            // Horizontal counter
            if (exp_hc == H_TOTAL) begin
                next_hc = 10'd0;
                next_vsenable = 1'b1;
            end else begin
                next_hc = exp_hc + 10'd1;
                next_vsenable = 1'b0;
            end

            // Vertical counter
            if (exp_vsenable) begin
                if (exp_vc == V_TOTAL) begin
                    next_vc = 10'd0;
                end else begin
                    next_vc = exp_vc + 10'd1;
                end
            end else begin
                next_vc = exp_vc;
            end

            // vidon: visible region
            if ((next_hc <= H_VISIBLE_END) && (next_vc <= V_VISIBLE_END)) begin
                next_vidon = 1'b1;
            end else begin
                next_vidon = 1'b0;
            end

            // vid_data generation for test pattern
            // Pattern: R = vc[3:0], G = hc[3:0], B = 4'h0
            if (next_vidon && (next_hc <= PATTERN_H_MAX) && (next_vc <= PATTERN_V_MAX)) begin
                next_vid_data = {next_vc[3:0], next_hc[3:0], 4'h0};
            end else begin
                next_vid_data = 12'h0;
            end

            // Expected RGB outputs
            if (next_vidon) begin
                next_VGA_R = next_vid_data[11:8];
                next_VGA_G = next_vid_data[7:4];
                next_VGA_B = next_vid_data[3:0];
            end else begin
                next_VGA_R = 4'h0;
                next_VGA_G = 4'h0;
                next_VGA_B = 4'h0;
            end

            // Update expected state
            exp_hc = next_hc;
            exp_vc = next_vc;
            exp_vsenable = next_vsenable;
            exp_vidon = next_vidon;
            exp_vid_data = next_vid_data;
            exp_VGA_R = next_VGA_R;
            exp_VGA_G = next_VGA_G;
            exp_VGA_B = next_VGA_B;
        end
    endtask

    // Task to check RGB outputs against expected values
    task check_rgb_outputs;
        begin
            if (exp_vidon) begin
                if (VGA_R !== exp_VGA_R) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R mismatch at hc=%0d, vc=%0d: expected %h, got %h",
                           exp_hc, exp_vc, exp_VGA_R, VGA_R);
                end
                if (VGA_G !== exp_VGA_G) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_G mismatch at hc=%0d, vc=%0d: expected %h, got %h",
                           exp_hc, exp_vc, exp_VGA_G, VGA_G);
                end
                if (VGA_B !== exp_VGA_B) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_B mismatch at hc=%0d, vc=%0d: expected %h, got %h",
                           exp_hc, exp_vc, exp_VGA_B, VGA_B);
                end
            end else begin
                if (VGA_R !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should be 0 outside visible region at hc=%0d, vc=%0d: got %h",
                           exp_hc, exp_vc, VGA_R);
                end
                if (VGA_G !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should be 0 outside visible region at hc=%0d, vc=%0d: got %h",
                           exp_hc, exp_vc, VGA_G);
                end
                if (VGA_B !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should be 0 outside visible region at hc=%0d, vc=%0d: got %h",
                           exp_hc, exp_vc, VGA_B);
                end
            end
        end
    endtask

    // Initialize and run test
    initial begin
        // Local variables for test control
        reg        hc_covered;
        reg        vc_covered;
        reg        pattern_checked;
        reg        non_visible_checked;
        integer    cycle_count;

        // Initialize DUT inputs
        clk_50 = 1'b0;
        reset_n = 1'b0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;

        // Initialize expected state
        exp_clk_25 = 1'b0;
        exp_hc = 10'd0;
        exp_vc = 10'd0;
        exp_vsenable = 1'b0;
        exp_vidon = 1'b0;
        exp_vid_data = 12'h0;
        exp_VGA_R = 4'h0;
        exp_VGA_G = 4'h0;
        exp_VGA_B = 4'h0;

        // Apply reset
        apply_reset;

        // Re-initialize expected state after reset
        exp_clk_25 = 1'b0;
        exp_hc = 10'd0;
        exp_vc = 10'd0;
        exp_vsenable = 1'b0;
        exp_vidon = 1'b0;
        exp_vid_data = 12'h0;
        exp_VGA_R = 4'h0;
        exp_VGA_G = 4'h0;
        exp_VGA_B = 4'h0;

        // Initialize coverage flags
        hc_covered = 1'b0;
        vc_covered = 1'b0;
        pattern_checked = 1'b0;
        non_visible_checked = 1'b0;
        cycle_count = 0;

        // Run simulation until coverage goals are met
        while ((!hc_covered || !vc_covered || !pattern_checked || !non_visible_checked) && cycle_count < 1000000) begin
            @(posedge clk_50);
            cycle_count = cycle_count + 1;
            exp_clk_25 = ~exp_clk_25;
            if (exp_clk_25) begin
                update_expected_state;
                check_rgb_outputs;

                // Update coverage flags
                if (exp_hc >= 480) begin
                    hc_covered = 1'b1;
                end
                if (exp_vc >= 400) begin
                    vc_covered = 1'b1;
                end

                // Check pattern area
                if (exp_vidon && (exp_hc <= PATTERN_H_MAX) && (exp_vc <= PATTERN_V_MAX)) begin
                    pattern_checked = 1'b1;
                end

                // Check non-visible region
                if (!exp_vidon) begin
                    non_visible_checked = 1'b1;
                end
            end
        end

        // Verify coverage
        if (!hc_covered) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not reach hc >= 480");
        end
        if (!vc_covered) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not reach vc >= 400");
        end
        if (!pattern_checked) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not check pattern area");
        end
        if (!non_visible_checked) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not check non-visible region");
        end

        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000;
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Simulation timeout");
    end

endmodule
