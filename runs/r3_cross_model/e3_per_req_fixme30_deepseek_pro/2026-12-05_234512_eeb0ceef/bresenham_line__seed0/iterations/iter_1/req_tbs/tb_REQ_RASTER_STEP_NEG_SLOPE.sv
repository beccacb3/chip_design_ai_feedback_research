// Testbench for REQ_RASTER_STEP_NEG_SLOPE
// Focuses on negative minor slope handling in raster_state
module tb_REQ_RASTER_STEP_NEG_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam TOTAL_WIDTH = POINT_WIDTH + SUBPIXEL_WIDTH;

    // Clock and reset
    reg clk;
    reg rst;

    // DUT inputs
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;

    // DUT outputs
    wire busy_o;
    wire valid_o;
    wire signed [POINT_WIDTH-1:0] major_o;
    wire signed [POINT_WIDTH-1:0] minor_o;
    wire x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBPIXEL_WIDTH)
    ) dut (
        .clk_i(clk),
        .rst_i(rst),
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
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        pixel0_x_i <= '0;
        pixel0_y_i <= '0;
        pixel1_x_i <= '0;
        pixel1_y_i <= '0;
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initiate line drawing and wait for first valid pixel
    // Returns when valid_o is high and busy_o is high (line in progress)
    task automatic start_line_and_wait_first(
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1
    );
        pixel0_x_i <= x0;
        pixel0_y_i <= y0;
        pixel1_x_i <= x1;
        pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk);
        draw_line_i <= 1'b0;

        // Wait for DUT to enter line_prep_state and become busy
        while (!busy_o) begin
            @(posedge clk);
        end

        // Now wait for the first valid pixel to appear
        // The DUT transitions: wait_state -> line_prep_state -> line_state -> raster_state
        // valid_o asserts in raster_state after line_state sets up the first pixel
        while (!valid_o) begin
            @(posedge clk);
        end
    endtask

    // Task to read next pixel and wait for valid
    task automatic read_pixel_and_wait_valid();
        read_pixel_i <= 1'b1;
        @(posedge clk);
        read_pixel_i <= 1'b0;
        // Wait for next valid pixel (may take cycles if DUT needs to compute)
        while (!valid_o && busy_o) begin
            @(posedge clk);
        end
    endtask

    // Task to wait until busy goes low
    task automatic wait_not_busy();
        while (busy_o) begin
            @(posedge clk);
        end
    endtask

    // Helper function to convert integer to fixed-point
    function automatic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] to_fixed(
        input integer val
    );
        return val <<< SUBPIXEL_WIDTH;
    endfunction

    // Helper function to extract integer part from fixed-point
    function automatic integer from_fixed(
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] val
    );
        return val >>> SUBPIXEL_WIDTH;
    endfunction

    // Helper function to extract integer part from major_o/minor_o (which are POINT_WIDTH bits)
    function automatic integer from_output(
        input signed [POINT_WIDTH-1:0] val
    );
        return val;
    endfunction

    // =========================================================================
    // Test: neg_slope_y_major
    // Description: Y-major line with negative minor slope.
    // For y-major lines, major coordinate (Y) should decrement.
    // Minor coordinate (X) should decrement when error condition is met.
    // =========================================================================
    task automatic test_neg_slope_y_major();
        integer x0_int, y0_int, x1_int, y1_int;
        integer expected_major, expected_minor;
        integer prev_major, prev_minor;
        integer pixel_count;

        $display("Running test_neg_slope_y_major...");

        // Choose endpoints: y-major, negative minor slope
        // (0,10) to (3,0): dy=10, dx=3, y-major, negative x slope
        x0_int = 0;
        y0_int = 10;
        x1_int = 3;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        // Check x_major_o
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected x_major_o=0 for y-major line");
        end

        // For y-major: major_o = Y, minor_o = X
        // First pixel should be (major=y0, minor=x0) = (10, 0)
        if (from_output(major_o) !== y0_int || from_output(minor_o) !== x0_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: First pixel mismatch. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                y0_int, x0_int, from_output(major_o), from_output(minor_o));
        end

        prev_major = from_output(major_o);
        prev_minor = from_output(minor_o);
        pixel_count = 1;

        // Read remaining pixels
        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;
                expected_major = prev_major - 1; // Y-major: major decrements

                // Check major decremented by 1
                if (from_output(major_o) !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Major coordinate did not decrement. Expected %0d, got %0d",
                        expected_major, from_output(major_o));
                end

                // Check minor coordinate behavior
                // For negative slope, minor should decrement when error condition met
                if (from_output(minor_o) !== prev_minor && from_output(minor_o) !== prev_minor - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Minor coordinate changed by more than 1. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                // Minor should never increment for negative slope
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Minor coordinate incremented for negative slope. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        // Verify we reached the endpoint
        if (prev_major !== y1_int || prev_minor !== x1_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Did not reach endpoint. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                y1_int, x1_int, prev_major, prev_minor);
        end

        $display("PASS: neg_slope_y_major - %0d pixels drawn, endpoint reached", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_x_major
    // Description: X-major line with negative minor slope.
    // For x-major lines, major coordinate (X) should increment.
    // Minor coordinate (Y) should decrement when error condition is met.
    // =========================================================================
    task automatic test_neg_slope_x_major();
        integer x0_int, y0_int, x1_int, y1_int;
        integer expected_major, expected_minor;
        integer prev_major, prev_minor;
        integer pixel_count;

        $display("Running test_neg_slope_x_major...");

        // Choose endpoints: x-major, negative minor slope
        // (0,10) to (10,0): dx=10, dy=10, x-major (dx >= dy), negative y slope
        x0_int = 0;
        y0_int = 10;
        x1_int = 10;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        // Check x_major_o
        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected x_major_o=1 for x-major line");
        end

        // For x-major: major_o = X, minor_o = Y
        // First pixel should be (major=x0, minor=y0) = (0, 10)
        if (from_output(major_o) !== x0_int || from_output(minor_o) !== y0_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: First pixel mismatch. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                x0_int, y0_int, from_output(major_o), from_output(minor_o));
        end

        prev_major = from_output(major_o);
        prev_minor = from_output(minor_o);
        pixel_count = 1;

        // Read remaining pixels
        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;
                expected_major = prev_major + 1; // X-major: major increments

                // Check major incremented by 1
                if (from_output(major_o) !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Major coordinate did not increment. Expected %0d, got %0d",
                        expected_major, from_output(major_o));
                end

                // Check minor coordinate behavior
                // For negative slope, minor should decrement when error condition met
                if (from_output(minor_o) !== prev_minor && from_output(minor_o) !== prev_minor - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Minor coordinate changed by more than 1. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                // Minor should never increment for negative slope
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Minor coordinate incremented for negative slope. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        // Verify we reached the endpoint
        if (prev_major !== x1_int || prev_minor !== y1_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Did not reach endpoint. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                x1_int, y1_int, prev_major, prev_minor);
        end

        $display("PASS: neg_slope_x_major - %0d pixels drawn, endpoint reached", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_y_major_steep
    // Description: Y-major line with very steep negative slope.
    // Tests error accumulation behavior more thoroughly.
    // =========================================================================
    task automatic test_neg_slope_y_major_steep();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer minor_changes;

        $display("Running test_neg_slope_y_major_steep...");

        // Steep y-major: (0,20) to (2,0): dy=20, dx=2
        x0_int = 0;
        y0_int = 20;
        x1_int = 2;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Expected x_major_o=0");
        end

        prev_major = from_output(major_o);
        prev_minor = from_output(minor_o);
        pixel_count = 1;
        minor_changes = 0;

        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                // Major must decrement by exactly 1 each step
                if (from_output(major_o) !== prev_major - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Major step != -1. Prev=%0d, Current=%0d",
                        prev_major, from_output(major_o));
                end

                // Minor must not increment
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Minor incremented. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                // Track minor changes
                if (from_output(minor_o) !== prev_minor) begin
                    if (from_output(minor_o) !== prev_minor - 1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Minor step != -1. Prev=%0d, Current=%0d",
                            prev_minor, from_output(minor_o));
                    end
                    minor_changes = minor_changes + 1;
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        // Verify endpoint
        if (prev_major !== y1_int || prev_minor !== x1_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Endpoint mismatch. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                y1_int, x1_int, prev_major, prev_minor);
        end

        // For dx=2, dy=20, we expect exactly 2 minor changes (one per dx step)
        if (minor_changes !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Expected 2 minor changes, got %0d", minor_changes);
        end

        $display("PASS: neg_slope_y_major_steep - %0d pixels, %0d minor changes", pixel_count, minor_changes);
    endtask

    // =========================================================================
    // Test: neg_slope_x_major_shallow
    // Description: X-major line with shallow negative slope.
    // =========================================================================
    task automatic test_neg_slope_x_major_shallow();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer minor_changes;

        $display("Running test_neg_slope_x_major_shallow...");

        // Shallow x-major: (0,3) to (20,0): dx=20, dy=3
        x0_int = 0;
        y0_int = 3;
        x1_int = 20;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Expected x_major_o=1");
        end

        prev_major = from_output(major_o);
        prev_minor = from_output(minor_o);
        pixel_count = 1;
        minor_changes = 0;

        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                // Major must increment by exactly 1 each step
                if (from_output(major_o) !== prev_major + 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Major step != +1. Prev=%0d, Current=%0d",
                        prev_major, from_output(major_o));
                end

                // Minor must not increment
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Minor incremented. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                // Track minor changes
                if (from_output(minor_o) !== prev_minor) begin
                    if (from_output(minor_o) !== prev_minor - 1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Minor step != -1. Prev=%0d, Current=%0d",
                            prev_minor, from_output(minor_o));
                    end
                    minor_changes = minor_changes + 1;
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        // Verify endpoint
        if (prev_major !== x1_int || prev_minor !== y1_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Endpoint mismatch. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                x1_int, y1_int, prev_major, prev_minor);
        end

        // For dx=20, dy=3, we expect exactly 3 minor changes
        if (minor_changes !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Expected 3 minor changes, got %0d", minor_changes);
        end

        $display("PASS: neg_slope_x_major_shallow - %0d pixels, %0d minor changes", pixel_count, minor_changes);
    endtask

    // =========================================================================
    // Test: neg_slope_equal_deltas
    // Description: X-major line with equal dx and dy, negative slope.
    // =========================================================================
    task automatic test_neg_slope_equal_deltas();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;

        $display("Running test_neg_slope_equal_deltas...");

        // Equal deltas: (0,5) to (5,0): dx=5, dy=5
        x0_int = 0;
        y0_int = 5;
        x1_int = 5;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        // For equal deltas, x_major_o should be 1 (x-major when dx >= dy)
        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Expected x_major_o=1");
        end

        prev_major = from_output(major_o);
        prev_minor = from_output(minor_o);
        pixel_count = 1;

        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                // Major must increment
                if (from_output(major_o) !== prev_major + 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Major step != +1. Prev=%0d, Current=%0d",
                        prev_major, from_output(major_o));
                end

                // Minor must not increment
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Minor incremented. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                // Minor change must be 0 or -1
                if (from_output(minor_o) !== prev_minor && from_output(minor_o) !== prev_minor - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Invalid minor step. Prev=%0d, Current=%0d",
                        prev_minor, from_output(minor_o));
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        if (prev_major !== x1_int || prev_minor !== y1_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Endpoint mismatch. Expected major=%0d minor=%0d, got major=%0d minor=%0d",
                x1_int, y1_int, prev_major, prev_minor);
        end

        $display("PASS: neg_slope_equal_deltas - %0d pixels drawn", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_single_step
    // Description: Line with only one step in minor direction.
    // =========================================================================
    task automatic test_neg_slope_single_step();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;

        $display("Running test_neg_slope_single_step...");

        // Single step: (0,1) to (1,0): dx=1, dy=1
        x0_int = 0;
        y0_int = 1;
        x1_int = 1;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        prev_major = from_output(major_o);
        prev_minor = from_output(minor_o);
        pixel_count = 1;

        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                if (from_output(major_o) !== prev_major + 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Major step != +1");
                end

                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Minor incremented");
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        if (prev_major !== x1_int || prev_minor !== y1_int) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Endpoint mismatch");
        end

        if (pixel_count !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Expected 2 pixels, got %0d", pixel_count);
        end

        $display("PASS: neg_slope_single_step - %0d pixels drawn", pixel_count);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;

        // Apply reset
        repeat(3) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Run all tests
        test_neg_slope_y_major();
        test_neg_slope_x_major();
        test_neg_slope_y_major_steep();
        test_neg_slope_x_major_shallow();
        test_neg_slope_equal_deltas();
        test_neg_slope_single_step();

        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        $finish;
    end

endmodule
