// Testbench for REQ_RASTER_STEP_NEG_SLOPE
// Focuses on negative minor slope handling in raster_state
// Accounts for DUT internal endpoint reordering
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

        // Wait for DUT to become busy
        while (!busy_o) begin
            @(posedge clk);
        end

        // Wait for the first valid pixel
        while (!valid_o) begin
            @(posedge clk);
        end
    endtask

    // Task to read next pixel and wait for valid
    task automatic read_pixel_and_wait_valid();
        read_pixel_i <= 1'b1;
        @(posedge clk);
        read_pixel_i <= 1'b0;
        while (!valid_o && busy_o) begin
            @(posedge clk);
        end
    endtask

    // Helper function to convert integer to fixed-point
    function automatic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] to_fixed(
        input integer val
    );
        return val <<< SUBPIXEL_WIDTH;
    endfunction

    // Helper function to extract integer part from major_o/minor_o
    function automatic integer from_output(
        input signed [POINT_WIDTH-1:0] val
    );
        return val;
    endfunction

    // =========================================================================
    // Test: neg_slope_y_major
    // Y-major line with negative minor slope.
    // Uses endpoints where DUT internal ordering preserves negative slope:
    // Start at larger Y with larger X, end at smaller Y with smaller X.
    // (3,10) to (0,0): dy=10, dx=3, y-major, negative x slope.
    // DUT should draw from y=10 down to y=0, x decreasing from 3 to 0.
    // =========================================================================
    task automatic test_neg_slope_y_major();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer first_major, first_minor;
        integer last_major, last_minor;
        integer major_dir;
        integer minor_dir_expected;

        $display("Running test_neg_slope_y_major...");

        // Endpoints chosen so DUT internal ordering preserves negative minor slope
        x0_int = 3;
        y0_int = 10;
        x1_int = 0;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        // Check x_major_o
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected x_major_o=0 for y-major line");
        end

        // Record first pixel
        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // For y-major: major_o = Y, minor_o = X
        // The DUT reorders endpoints. We observe the actual first pixel.
        // Since we provided (3,10) and (0,0), the DUT should start at y=10, x=3
        // and move toward y=0, x=0 with negative minor slope.
        if (first_major !== 10 || first_minor !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Unexpected first pixel. Expected major=10 minor=3, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
        pixel_count = 1;

        // Determine expected major direction from first and last expected points
        // DUT should end at (0,0) for y-major: major=0, minor=0
        // So major should decrement
        major_dir = -1;
        minor_dir_expected = -1; // negative slope: minor decrements when it changes

        // Read remaining pixels
        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                // Check major direction
                if (major_dir == -1) begin
                    if (from_output(major_o) !== prev_major - 1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Major coordinate did not decrement. Expected %0d, got %0d",
                            prev_major - 1, from_output(major_o));
                    end
                end else begin
                    if (from_output(major_o) !== prev_major + 1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Major coordinate did not increment. Expected %0d, got %0d",
                            prev_major + 1, from_output(major_o));
                    end
                end

                // Check minor coordinate behavior for negative slope
                // Minor should either stay same or decrement by 1
                if (from_output(minor_o) !== prev_minor && from_output(minor_o) !== prev_minor - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Minor coordinate changed by more than 1 or wrong direction. Prev=%0d, Current=%0d",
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

        last_major = prev_major;
        last_minor = prev_minor;

        // Verify we reached the expected endpoint
        if (last_major !== 0 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Did not reach expected endpoint (0,0). Got major=%0d minor=%0d",
                last_major, last_minor);
        end

        $display("PASS: neg_slope_y_major - %0d pixels drawn, endpoint reached", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_x_major
    // X-major line with negative minor slope.
    // Uses endpoints where DUT internal ordering preserves negative slope:
    // Start at smaller X with larger Y, end at larger X with smaller Y.
    // (0,10) to (10,0): dx=10, dy=10, x-major, negative y slope.
    // DUT should draw from x=0 to x=10, y decreasing from 10 to 0.
    // =========================================================================
    task automatic test_neg_slope_x_major();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_x_major...");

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

        // Record first pixel
        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // For x-major: major_o = X, minor_o = Y
        // DUT should start at x=0, y=10
        if (first_major !== 0 || first_minor !== 10) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Unexpected first pixel. Expected major=0 minor=10, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
        pixel_count = 1;

        // Read remaining pixels
        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                // Major must increment by exactly 1 each step
                if (from_output(major_o) !== prev_major + 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Major coordinate did not increment. Expected %0d, got %0d",
                        prev_major + 1, from_output(major_o));
                end

                // Check minor coordinate behavior for negative slope
                if (from_output(minor_o) !== prev_minor && from_output(minor_o) !== prev_minor - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Minor coordinate changed by more than 1 or wrong direction. Prev=%0d, Current=%0d",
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

        last_major = prev_major;
        last_minor = prev_minor;

        // Verify endpoint
        if (last_major !== 10 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Did not reach expected endpoint (10,0). Got major=%0d minor=%0d",
                last_major, last_minor);
        end

        $display("PASS: neg_slope_x_major - %0d pixels drawn, endpoint reached", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_y_major_steep
    // Y-major line with very steep negative slope.
    // (2,20) to (0,0): dy=20, dx=2, y-major, negative x slope.
    // DUT should draw from y=20 down to y=0, x decreasing from 2 to 0.
    // =========================================================================
    task automatic test_neg_slope_y_major_steep();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer minor_changes;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_y_major_steep...");

        x0_int = 2;
        y0_int = 20;
        x1_int = 0;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Expected x_major_o=0");
        end

        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // DUT should start at y=20, x=2
        if (first_major !== 20 || first_minor !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Unexpected first pixel. Expected major=20 minor=2, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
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

        last_major = prev_major;
        last_minor = prev_minor;

        // Verify endpoint
        if (last_major !== 0 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Endpoint mismatch. Expected major=0 minor=0, got major=%0d minor=%0d",
                last_major, last_minor);
        end

        // For dx=2, dy=20, we expect exactly 2 minor changes
        if (minor_changes !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_steep: Expected 2 minor changes, got %0d", minor_changes);
        end

        $display("PASS: neg_slope_y_major_steep - %0d pixels, %0d minor changes", pixel_count, minor_changes);
    endtask

    // =========================================================================
    // Test: neg_slope_x_major_shallow
    // X-major line with shallow negative slope.
    // (0,3) to (20,0): dx=20, dy=3, x-major, negative y slope.
    // DUT should draw from x=0 to x=20, y decreasing from 3 to 0.
    // =========================================================================
    task automatic test_neg_slope_x_major_shallow();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer minor_changes;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_x_major_shallow...");

        x0_int = 0;
        y0_int = 3;
        x1_int = 20;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Expected x_major_o=1");
        end

        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // DUT should start at x=0, y=3
        if (first_major !== 0 || first_minor !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Unexpected first pixel. Expected major=0 minor=3, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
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

        last_major = prev_major;
        last_minor = prev_minor;

        // Verify endpoint
        if (last_major !== 20 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Endpoint mismatch. Expected major=20 minor=0, got major=%0d minor=%0d",
                last_major, last_minor);
        end

        // For dx=20, dy=3, we expect exactly 3 minor changes
        if (minor_changes !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major_shallow: Expected 3 minor changes, got %0d", minor_changes);
        end

        $display("PASS: neg_slope_x_major_shallow - %0d pixels, %0d minor changes", pixel_count, minor_changes);
    endtask

    // =========================================================================
    // Test: neg_slope_equal_deltas
    // X-major line with equal dx and dy, negative slope.
    // (0,5) to (5,0): dx=5, dy=5, x-major, negative y slope.
    // DUT should draw from x=0 to x=5, y decreasing from 5 to 0.
    // =========================================================================
    task automatic test_neg_slope_equal_deltas();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_equal_deltas...");

        x0_int = 0;
        y0_int = 5;
        x1_int = 5;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        // For equal deltas, x_major_o should be 1
        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Expected x_major_o=1");
        end

        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // DUT should start at x=0, y=5
        if (first_major !== 0 || first_minor !== 5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Unexpected first pixel. Expected major=0 minor=5, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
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

        last_major = prev_major;
        last_minor = prev_minor;

        if (last_major !== 5 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_equal_deltas: Endpoint mismatch. Expected major=5 minor=0, got major=%0d minor=%0d",
                last_major, last_minor);
        end

        $display("PASS: neg_slope_equal_deltas - %0d pixels drawn", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_single_step
    // Line with only one step in minor direction.
    // (0,1) to (1,0): dx=1, dy=1, x-major, negative y slope.
    // DUT should draw from x=0 to x=1, y decreasing from 1 to 0.
    // =========================================================================
    task automatic test_neg_slope_single_step();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_single_step...");

        x0_int = 0;
        y0_int = 1;
        x1_int = 1;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // DUT should start at x=0, y=1
        if (first_major !== 0 || first_minor !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Unexpected first pixel. Expected major=0 minor=1, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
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

        last_major = prev_major;
        last_minor = prev_minor;

        if (last_major !== 1 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Endpoint mismatch. Expected major=1 minor=0, got major=%0d minor=%0d",
                last_major, last_minor);
        end

        if (pixel_count !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_single_step: Expected 2 pixels, got %0d", pixel_count);
        end

        $display("PASS: neg_slope_single_step - %0d pixels drawn", pixel_count);
    endtask

    // =========================================================================
    // Test: neg_slope_inc_minor
    // Verify that minor coordinate decrements when error condition is met.
    // Uses a line where we can predict exactly when minor should change.
    // (0,10) to (3,0): dx=3, dy=10, y-major, negative x slope.
    // DUT should draw from y=10 down to y=0, x decreasing from 3 to 0.
    // With dy=10, dx=3, minor changes every ~3.33 major steps.
    // =========================================================================
    task automatic test_neg_slope_inc_minor();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer minor_changes;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_inc_minor...");

        x0_int = 3;
        y0_int = 10;
        x1_int = 0;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected x_major_o=0");
        end

        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // DUT should start at y=10, x=3
        if (first_major !== 10 || first_minor !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Unexpected first pixel. Expected major=10 minor=3, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
        pixel_count = 1;
        minor_changes = 0;

        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;

                // Major must decrement
                if (from_output(major_o) !== prev_major - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Major step != -1");
                end

                // Minor must not increment
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Minor incremented");
                end

                // Track minor changes
                if (from_output(minor_o) !== prev_minor) begin
                    if (from_output(minor_o) !== prev_minor - 1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Minor step != -1");
                    end
                    minor_changes = minor_changes + 1;
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        last_major = prev_major;
        last_minor = prev_minor;

        if (last_major !== 0 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Endpoint mismatch");
        end

        // For dx=3, dy=10, we expect exactly 3 minor changes
        if (minor_changes !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected 3 minor changes, got %0d", minor_changes);
        end

        $display("PASS: neg_slope_inc_minor - %0d pixels, %0d minor changes", pixel_count, minor_changes);
    endtask

    // =========================================================================
    // Test: neg_slope_no_inc_minor
    // Verify that minor coordinate does NOT change when error condition is NOT met.
    // Uses a line with large major delta and small minor delta.
    // (0,20) to (1,0): dx=1, dy=20, y-major, negative x slope.
    // DUT should draw from y=20 down to y=0, x decreasing from 1 to 0.
    // Only 1 minor change expected over 20 major steps.
    // =========================================================================
    task automatic test_neg_slope_no_inc_minor();
        integer x0_int, y0_int, x1_int, y1_int;
        integer prev_major, prev_minor;
        integer pixel_count;
        integer minor_changes;
        integer steps_since_minor_change;
        integer first_major, first_minor;
        integer last_major, last_minor;

        $display("Running test_neg_slope_no_inc_minor...");

        x0_int = 1;
        y0_int = 20;
        x1_int = 0;
        y1_int = 0;

        apply_reset();
        start_line_and_wait_first(to_fixed(x0_int), to_fixed(y0_int), to_fixed(x1_int), to_fixed(y1_int));

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected x_major_o=0");
        end

        first_major = from_output(major_o);
        first_minor = from_output(minor_o);

        // DUT should start at y=20, x=1
        if (first_major !== 20 || first_minor !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Unexpected first pixel. Expected major=20 minor=1, got major=%0d minor=%0d",
                first_major, first_minor);
        end

        prev_major = first_major;
        prev_minor = first_minor;
        pixel_count = 1;
        minor_changes = 0;
        steps_since_minor_change = 0;

        while (busy_o) begin
            read_pixel_and_wait_valid();
            if (valid_o) begin
                pixel_count = pixel_count + 1;
                steps_since_minor_change = steps_since_minor_change + 1;

                // Major must decrement
                if (from_output(major_o) !== prev_major - 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Major step != -1");
                end

                // Minor must not increment
                if (from_output(minor_o) > prev_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Minor incremented");
                end

                // Track minor changes
                if (from_output(minor_o) !== prev_minor) begin
                    if (from_output(minor_o) !== prev_minor - 1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Minor step != -1");
                    end
                    minor_changes = minor_changes + 1;
                    // Verify that minor didn't change for several steps before this
                    if (steps_since_minor_change < 5) begin
                        $display("INFO: neg_slope_no_inc_minor: Minor changed after %0d steps", steps_since_minor_change);
                    end
                    steps_since_minor_change = 0;
                end

                prev_major = from_output(major_o);
                prev_minor = from_output(minor_o);
            end
        end

        last_major = prev_major;
        last_minor = prev_minor;

        if (last_major !== 0 || last_minor !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Endpoint mismatch");
        end

        // For dx=1, dy=20, we expect exactly 1 minor change
        if (minor_changes !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected 1 minor change, got %0d", minor_changes);
        end

        $display("PASS: neg_slope_no_inc_minor - %0d pixels, %0d minor changes", pixel_count, minor_changes);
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
        test_neg_slope_inc_minor();
        test_neg_slope_no_inc_minor();

        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        $finish;
    end

endmodule
