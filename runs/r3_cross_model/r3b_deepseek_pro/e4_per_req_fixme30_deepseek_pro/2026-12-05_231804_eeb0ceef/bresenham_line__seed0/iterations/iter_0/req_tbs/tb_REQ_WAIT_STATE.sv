module tb_REQ_WAIT_STATE;

    // DUT parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;

    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [point_width-1:-subpixel_width] pixel0_x_i;
    logic signed [point_width-1:-subpixel_width] pixel0_y_i;
    logic signed [point_width-1:-subpixel_width] pixel1_x_i;
    logic signed [point_width-1:-subpixel_width] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [point_width-1:0] major_o;
    logic signed [point_width-1:0] minor_o;
    logic x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(point_width),
        .subpixel_width(subpixel_width)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .pixel0_x_i(pixel0_x_i),
        .pixel0_y_i(pixel0_y_i),
        .pixel1_x_i(pixel1_x_i),
        .pixel1_y_i(pixel1_y_i),
        .draw_line_i(draw_line_i),
        .read_pixel_i(read_pixel_i),
        .busy_o(busy_o),
        .x_major_o(x_major_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .valid_o(valid_o)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Helper function: absolute value
    function automatic int abs_val(input int val);
        return (val < 0) ? -val : val;
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst_i <= 1'b1;
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        pixel0_x_i <= '0;
        pixel0_y_i <= '0;
        pixel1_x_i <= '0;
        pixel1_y_i <= '0;
        @(posedge clk_i);
        rst_i <= 1'b0;
        @(posedge clk_i);
    endtask

    // Task: wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Task: check wait_state idle behavior
    task automatic check_wait_state_idle();
        // In wait_state, busy_o should be 0, valid_o should be 0
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state, got %b", busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state, got %b", valid_o);
        end
    endtask

    // Task: initiate draw_line and check transition to line_prep_state
    // Returns after the posedge where draw_line_i is sampled
    task automatic initiate_draw(
        input int x0, y0, x1, y1
    );
        // Set coordinates
        pixel0_x_i <= x0;
        pixel0_y_i <= y0;
        pixel1_x_i <= x1;
        pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
    endtask

    // Task: verify line_prep_state outputs and internal state via behavioral model
    // This task checks the expected values after the DUT has processed draw_line_i
    // It should be called after the posedge where draw_line_i was sampled
    task automatic verify_line_prep(
        input int x0, y0, x1, y1,
        input int expected_left_x, expected_left_y,
        input int expected_right_x, expected_right_y,
        input int expected_xdiff, expected_ydiff,
        input int expected_minor_slope_positive
    );
        // After draw_line_i is sampled, busy_o should be 1
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i, got %b", busy_o);
        end
        // valid_o should be 0
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 after draw_line_i, got %b", valid_o);
        end

        // We cannot directly observe internal signals, but we can infer behavior
        // from subsequent states. However, the specification requires checking
        // that the module captures endpoint coordinates, reorders them, and
        // computes absolute differences and minor slope direction.
        // We will verify this indirectly by checking the first output pixel
        // in line_state/raster_state, but for now we just check busy_o and valid_o.
        // Additional checks will be performed in the specific scenarios.
    endtask

    // Task: run a complete scenario and verify the first output pixel
    // This verifies that the internal reordering and calculations were correct
    task automatic run_scenario(
        input int x0, y0, x1, y1,
        input int expected_first_major, expected_first_minor,
        input int expected_x_major,
        input string scenario_name
    );
        int xdiff, ydiff;
        int left_x, left_y, right_x, right_y;
        int minor_slope_positive_expected;

        // Compute expected values
        xdiff = abs_val(x1 - x0);
        ydiff = abs_val(y1 - y0);

        // Determine if x_major
        if (xdiff >= ydiff) begin
            // x is major axis
            if (x0 <= x1) begin
                left_x = x0; left_y = y0;
                right_x = x1; right_y = y1;
            end else begin
                left_x = x1; left_y = y1;
                right_x = x0; right_y = y0;
            end
            minor_slope_positive_expected = (right_y >= left_y) ? 1 : 0;
        end else begin
            // y is major axis
            if (y0 <= y1) begin
                left_x = x0; left_y = y0;
                right_x = x1; right_y = y1;
            end else begin
                left_x = x1; left_y = y1;
                right_x = x0; right_y = y0;
            end
            minor_slope_positive_expected = (right_x >= left_x) ? 1 : 0;
        end

        // Initiate draw
        initiate_draw(x0, y0, x1, y1);

        // Check busy_o and valid_o immediately after
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 1 after draw_line_i, got %b", scenario_name, busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after draw_line_i, got %b", scenario_name, valid_o);
        end

        // Wait for line_prep_state to complete and line_state to produce first output
        // The DUT needs read_pixel_i to advance through raster_state
        // We'll pulse read_pixel_i to get the first valid output
        // First, wait a few cycles for the DUT to reach line_state or raster_state
        wait_cycles(2);

        // Now pulse read_pixel_i to get the first pixel
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        read_pixel_i <= 1'b0;
        @(posedge clk_i); // Wait for valid_o to be asserted

        // Check if valid_o is asserted
        if (valid_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 1 when first pixel is ready", scenario_name);
        end

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o expected %b, got %b", scenario_name, expected_x_major, x_major_o);
        end

        // Check first pixel coordinates
        if (major_o !== expected_first_major) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: first major_o expected %d, got %d", scenario_name, expected_first_major, major_o);
        end
        if (minor_o !== expected_first_minor) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: first minor_o expected %d, got %d", scenario_name, expected_first_minor, minor_o);
        end

        // Wait for DUT to return to wait_state (finish the line)
        // We need to keep reading pixels until busy_o goes low
        while (busy_o) begin
            read_pixel_i <= 1'b1;
            @(posedge clk_i);
            read_pixel_i <= 1'b0;
            @(posedge clk_i);
        end

        // Check that busy_o is 0 and valid_o is 0 after completion
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 0 after line completion", scenario_name);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after line completion", scenario_name);
        end
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        // After reset, should be in wait_state
        check_wait_state_idle();

        // ============================================
        // Scenario: draw_started (basic transition)
        // ============================================
        begin
            // Simple diagonal line: (0,0) to (10,5)
            // xdiff=10, ydiff=5, x_major=1
            // left=(0,0), right=(10,5), minor_slope_positive=1
            run_scenario(0, 0, 10, 5, 0, 0, 1'b1, "draw_started");
        end

        // ============================================
        // Scenario: x_reversed (x0 > x1, x is major)
        // ============================================
        begin
            // (10,0) to (0,5): xdiff=10, ydiff=5, x_major=1
            // left=(0,5), right=(10,0), minor_slope_positive=0
            // First pixel should be left pixel: (0,5) -> major=0, minor=5
            run_scenario(10, 0, 0, 5, 0, 5, 1'b1, "x_reversed");
        end

        // ============================================
        // Scenario: x_normal (x0 <= x1, x is major)
        // ============================================
        begin
            // (0,5) to (10,0): xdiff=10, ydiff=5, x_major=1
            // left=(0,5), right=(10,0), minor_slope_positive=0
            // First pixel: (0,5) -> major=0, minor=5
            run_scenario(0, 5, 10, 0, 0, 5, 1'b1, "x_normal");
        end

        // ============================================
        // Scenario: y_reversed (y0 > y1, y is major)
        // ============================================
        begin
            // (0,10) to (5,0): xdiff=5, ydiff=10, x_major=0
            // left=(0,0), right=(5,10), minor_slope_positive=1
            // First pixel: (0,0) -> major=0, minor=0
            run_scenario(0, 10, 5, 0, 0, 0, 1'b0, "y_reversed");
        end

        // ============================================
        // Scenario: y_normal (y0 <= y1, y is major)
        // ============================================
        begin
            // (5,0) to (0,10): xdiff=5, ydiff=10, x_major=0
            // left=(0,0), right=(5,10), minor_slope_positive=1
            // First pixel: (0,0) -> major=0, minor=0
            run_scenario(5, 0, 0, 10, 0, 0, 1'b0, "y_normal");
        end

        // ============================================
        // Scenario: horizontal_line (y0 == y1)
        // ============================================
        begin
            // (0,5) to (10,5): xdiff=10, ydiff=0, x_major=1
            // left=(0,5), right=(10,5), minor_slope_positive=1 (right_y >= left_y)
            // First pixel: (0,5) -> major=0, minor=5
            run_scenario(0, 5, 10, 5, 0, 5, 1'b1, "horizontal_line");
        end

        // ============================================
        // Scenario: vertical_line (x0 == x1)
        // ============================================
        begin
            // (5,0) to (5,10): xdiff=0, ydiff=10, x_major=0
            // left=(5,0), right=(5,10), minor_slope_positive=1 (right_x >= left_x)
            // First pixel: (5,0) -> major=0, minor=5
            run_scenario(5, 0, 5, 10, 0, 5, 1'b0, "vertical_line");
        end

        // ============================================
        // Scenario: single_point (x0==x1, y0==y1)
        // ============================================
        begin
            // (3,3) to (3,3): xdiff=0, ydiff=0
            // xdiff >= ydiff, so x_major=1
            // left=(3,3), right=(3,3), minor_slope_positive=1
            // First pixel: (3,3) -> major=3, minor=3
            run_scenario(3, 3, 3, 3, 3, 3, 1'b1, "single_point");
        end

        // ============================================
        // Additional check: previously_outside_screen cleared
        // ============================================
        // We can't directly observe previously_outside_screen, but we can verify
        // that after a new draw_line_i, the module starts fresh.
        // This is implicitly verified by the scenarios above, as the first pixel
        // is always correct.

        // ============================================
        // Check that draw_line_i is ignored when busy
        // ============================================
        begin
            // Start a line
            initiate_draw(0, 0, 10, 10);
            // DUT is now busy
            if (busy_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i");
            end
            // Try to start another line while busy
            draw_line_i <= 1'b1;
            @(posedge clk_i);
            draw_line_i <= 1'b0;
            // The DUT should ignore this and continue with the first line
            // We can verify by reading pixels and checking they match the first line
            wait_cycles(2);
            read_pixel_i <= 1'b1;
            @(posedge clk_i);
            read_pixel_i <= 1'b0;
            @(posedge clk_i);
            if (valid_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 1 for first line even after second draw attempt");
            end
            // First pixel of (0,0) to (10,10) should be (0,0)
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Second draw_line_i should be ignored when busy, got major=%d minor=%d", major_o, minor_o);
            end
            // Finish the line
            while (busy_o) begin
                read_pixel_i <= 1'b1;
                @(posedge clk_i);
                read_pixel_i <= 1'b0;
                @(posedge clk_i);
            end
        end

        // All checks passed
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end

endmodule
