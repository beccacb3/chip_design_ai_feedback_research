module tb_REQ_RASTER_STEP_POS_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam TOTAL_WIDTH = POINT_WIDTH + SUBPIXEL_WIDTH;

    // DUT interface
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [POINT_WIDTH-1:0] major_o;
    logic signed [POINT_WIDTH-1:0] minor_o;
    logic x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBPIXEL_WIDTH)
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

    // Task to reset DUT
    task automatic reset_dut;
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

    // Task to initiate line drawing and wait for preparation to complete
    task automatic start_line(
        input integer x0, y0, x1, y1
    );
        pixel0_x_i <= x0 <<< SUBPIXEL_WIDTH;
        pixel0_y_i <= y0 <<< SUBPIXEL_WIDTH;
        pixel1_x_i <= x1 <<< SUBPIXEL_WIDTH;
        pixel1_y_i <= y1 <<< SUBPIXEL_WIDTH;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        // Wait for busy to assert (line_prep_state starts)
        @(posedge clk_i);
        while (!busy_o) @(posedge clk_i);
        // Wait for busy to deassert (line_prep_state and line_state complete,
        // DUT is now in raster_state waiting for read_pixel_i)
        while (busy_o) @(posedge clk_i);
    endtask

    // Task to read next pixel
    task automatic read_pixel;
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        read_pixel_i <= 1'b0;
        @(posedge clk_i);
    endtask

    // Task to verify raster step with positive slope
    task automatic verify_raster_step_pos_slope(
        input integer x0, y0, x1, y1,
        input string scenario_name
    );
        integer xdiff, ydiff;
        integer left_x, left_y, right_x, right_y;
        integer major_start, minor_start;
        integer expected_major_val, expected_minor_val;
        integer expected_eps_val;
        integer local_delta_major, local_delta_minor;
        integer local_major_goal;
        integer local_minor_slope_positive;
        integer local_x_major;
        integer local_major_inc, local_minor_inc;
        integer local_eps;
        integer step;
        integer max_steps;
        integer temp_val;

        $display("Testing scenario: %s", scenario_name);

        // Calculate expected parameters (mirror DUT logic)
        if (x1 > x0) begin
            xdiff = x1 - x0;
        end else begin
            xdiff = x0 - x1;
        end
        if (y1 > y0) begin
            ydiff = y1 - y0;
        end else begin
            ydiff = y0 - y1;
        end

        if (xdiff >= ydiff) begin
            local_x_major = 1;
            local_delta_major = xdiff;
            local_delta_minor = ydiff;
            if (x0 <= x1) begin
                left_x = x0; left_y = y0;
                right_x = x1; right_y = y1;
            end else begin
                left_x = x1; left_y = y1;
                right_x = x0; right_y = y0;
            end
            major_start = left_x;
            minor_start = left_y;
            local_major_goal = right_x;
            local_minor_slope_positive = (right_y >= left_y) ? 1 : 0;
            local_major_inc = 1;
            local_minor_inc = local_minor_slope_positive ? 1 : -1;
        end else begin
            local_x_major = 0;
            local_delta_major = ydiff;
            local_delta_minor = xdiff;
            if (y0 <= y1) begin
                left_x = x0; left_y = y0;
                right_x = x1; right_y = y1;
            end else begin
                left_x = x1; left_y = y1;
                right_x = x0; right_y = y0;
            end
            major_start = left_y;
            minor_start = left_x;
            local_major_goal = right_y;
            local_minor_slope_positive = (right_x >= left_x) ? 1 : 0;
            local_major_inc = 1;
            local_minor_inc = local_minor_slope_positive ? 1 : -1;
        end

        // Only test positive minor slope scenarios
        if (local_minor_slope_positive != 1) begin
            $display("Skipping %s: not positive minor slope", scenario_name);
        end else begin
            local_eps = 2 * local_delta_minor - local_delta_major;

            // Start the line
            start_line(x0, y0, x1, y1);

            // Check x_major_o
            if (x_major_o !== local_x_major) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: x_major_o mismatch. Expected %0d, got %0d",
                       scenario_name, local_x_major, x_major_o);
            end

            // Read first pixel (initial pixel from line_state)
            read_pixel();
            if (valid_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: First pixel not valid", scenario_name);
            end
            if (major_o !== major_start) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: First major mismatch. Expected %0d, got %0d",
                       scenario_name, major_start, major_o);
            end
            if (minor_o !== minor_start) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: First minor mismatch. Expected %0d, got %0d",
                       scenario_name, minor_start, minor_o);
            end

            // Now step through raster_state
            expected_major_val = major_start + local_major_inc;
            expected_minor_val = minor_start;
            expected_eps_val = local_eps;
            max_steps = local_delta_major;

            for (step = 0; step < max_steps; step++) begin
                read_pixel();
                if (valid_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Step %0d pixel not valid", scenario_name, step);
                end

                // Check major coordinate
                if (major_o !== expected_major_val) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Step %0d major mismatch. Expected %0d, got %0d",
                           scenario_name, step, expected_major_val, major_o);
                end

                // Check minor coordinate
                if (minor_o !== expected_minor_val) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Step %0d minor mismatch. Expected %0d, got %0d",
                           scenario_name, step, expected_minor_val, minor_o);
                end

                // Update expected values using Bresenham algorithm
                temp_val = 2 * expected_eps_val + local_delta_minor;
                if (temp_val >= local_delta_major) begin
                    expected_minor_val = expected_minor_val + local_minor_inc;
                    expected_eps_val = expected_eps_val + local_delta_minor - local_delta_major;
                end else begin
                    expected_eps_val = expected_eps_val + local_delta_minor;
                end
                expected_major_val = expected_major_val + local_major_inc;
            end

            // After all pixels, valid should go low on next read
            read_pixel();
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: valid_o should be low after line complete", scenario_name);
            end

            $display("PASS: %s", scenario_name);
        end
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;

        // Reset
        reset_dut();

        // Test 1: pos_slope_x_major - X major, positive minor slope, increment minor
        // Line from (0,0) to (5,3) - slope 3/5, x major, positive minor slope
        // eps starts at 2*3 - 5 = 1, so first step increments minor
        verify_raster_step_pos_slope(0, 0, 5, 3, "pos_slope_x_major_inc_minor");

        // Test 2: pos_slope_x_major - X major, positive minor slope, no increment minor
        // Line from (0,0) to (5,1) - slope 1/5, x major, positive minor slope
        // eps starts at 2*1 - 5 = -3, so first step does NOT increment minor
        verify_raster_step_pos_slope(0, 0, 5, 1, "pos_slope_x_major_no_inc_minor");

        // Test 3: pos_slope_y_major - Y major, positive minor slope, increment minor
        // Line from (0,0) to (3,5) - slope 5/3, y major, positive minor slope
        // eps starts at 2*3 - 5 = 1, so first step increments minor
        verify_raster_step_pos_slope(0, 0, 3, 5, "pos_slope_y_major_inc_minor");

        // Test 4: pos_slope_y_major - Y major, positive minor slope, no increment minor
        // Line from (0,0) to (1,5) - slope 5/1, y major, positive minor slope
        // eps starts at 2*1 - 5 = -3, so first step does NOT increment minor
        verify_raster_step_pos_slope(0, 0, 1, 5, "pos_slope_y_major_no_inc_minor");

        // Test 5: pos_slope_inc_minor - specifically test the increment minor condition
        // Line from (0,0) to (4,3) - x major, eps=2*3-4=2 >=0, increments minor
        verify_raster_step_pos_slope(0, 0, 4, 3, "pos_slope_inc_minor");

        // Test 6: pos_slope_no_inc_minor - specifically test the no-increment condition
        // Line from (0,0) to (4,1) - x major, eps=2*1-4=-2 <0, no increment
        verify_raster_step_pos_slope(0, 0, 4, 1, "pos_slope_no_inc_minor");

        // Test 7: Edge case - line with delta_major == delta_minor (diagonal)
        // Line from (0,0) to (3,3) - x major, eps=2*3-3=3 >=0, increments minor every step
        verify_raster_step_pos_slope(0, 0, 3, 3, "pos_slope_diagonal");

        // Test 8: Reverse direction - line from right to left, x major
        // Line from (5,0) to (0,3) - x major, positive minor slope
        verify_raster_step_pos_slope(5, 0, 0, 3, "pos_slope_reverse_x");

        // Test 9: Reverse direction - line from top to bottom, y major
        // Line from (0,5) to (3,0) - y major, positive minor slope
        verify_raster_step_pos_slope(0, 5, 3, 0, "pos_slope_reverse_y");

        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end

endmodule
