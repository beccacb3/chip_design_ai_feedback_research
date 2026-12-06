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

    // Task to compute expected vid_data and RGB outputs from current hc/vc
    task compute_expected_outputs;
        reg [3:0] hc_low;
        reg [3:0] vc_low;
        begin
            // Determine vidon for current hc/vc
            if ((exp_hc <= H_VISIBLE_END) && (exp_vc <= V_VISIBLE_END)) begin
                exp_vidon = 1'b1;
            end else begin
                exp_vidon = 1'b0;
            end

            // Compute vid_data based on current hc/vc (test pattern)
            if (exp_vidon && (exp_hc <= PATTERN_H_MAX) && (exp_vc <= PATTERN_V_MAX)) begin
                hc_low = exp_hc[3:0];
                vc_low = exp_vc[3:0];
                exp_vid_data = {vc_low, hc_low, 4'h0};
            end else begin
                exp_vid_data = 12'h0;
            end

            // Compute expected RGB outputs
            if (exp_vidon) begin
                exp_VGA_R = exp_vid_data[11:8];
                exp_VGA_G = exp_vid_data[7:4];
                exp_VGA_B = exp_vid_data[3:0];
            end else begin
                exp_VGA_R = 4'h0;
                exp_VGA_G = 4'h0;
                exp_VGA_B = 4'h0;
            end
        end
    endtask

    // Task to update expected counters for next cycle
    task update_expected_counters;
        reg [9:0] next_hc;
        reg [9:0] next_vc;
        begin
            // Horizontal counter
            if (exp_hc == H_TOTAL) begin
                next_hc = 10'd0;
                exp_vsenable = 1'b1;
            end else begin
                next_hc = exp_hc + 10'd1;
                exp_vsenable = 1'b0;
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

            // Update counters
            exp_hc = next_hc;
            exp_vc = next_vc;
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
                // First compute expected outputs from CURRENT hc/vc
                compute_expected_outputs;

                // Check DUT outputs against expected values
                check_rgb_outputs;

                // Update coverage flags based on current state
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

                // Then update counters for next cycle
                update_expected_counters;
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
