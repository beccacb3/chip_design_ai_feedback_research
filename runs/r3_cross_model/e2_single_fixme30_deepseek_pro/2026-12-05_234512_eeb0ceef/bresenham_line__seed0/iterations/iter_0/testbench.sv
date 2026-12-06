// Self-checking testbench for bresenham_line module
// Tests all specification behaviors and corner cases

module tb_bresenham_line;

    // DUT parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    parameter wait_state = 0, line_prep_state = 1, line_state = 2, raster_state = 3;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // DUT inputs
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;

    // DUT outputs
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;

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

    // Test control
    integer test_num;
    integer errors;
    integer pixel_count;
    integer expected_major;
    integer expected_minor;
    integer expected_valid;
    integer expected_busy;
    integer expected_x_major;
    integer i;

    // Helper function: extract integer part from fixed-point
    function integer get_int(input signed [point_width-1:-subpixel_width] val);
        get_int = val >>> subpixel_width;
    endfunction

    // Helper function: check if point is inside screen (0 to 2^point_width-1)
    function integer is_inside(input integer x, input integer y);
        is_inside = (x >= 0 && x < (1 << point_width) && y >= 0 && y < (1 << point_width));
    endfunction

    // Task: apply reset
    task apply_reset();
        rst_i = 1;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask

    // Task: check reset state
    task check_reset_state();
        if (busy_o !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: busy_o should be 0 after reset, got %b", busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: valid_o should be 0 after reset, got %b", valid_o);
        end
        if (x_major_o !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: x_major_o should be 0 after reset, got %b", x_major_o);
        end
    endtask

    // Task: initialize inputs to default
    task init_inputs();
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
    endtask

    // Task: wait for specific number of cycles
    task wait_cycles(input integer n);
        repeat (n) @(posedge clk_i);
        #1;
    endtask

    // Task: start drawing a line
    task start_draw(input signed [point_width-1:-subpixel_width] x0,
                    input signed [point_width-1:-subpixel_width] y0,
                    input signed [point_width-1:-subpixel_width] x1,
                    input signed [point_width-1:-subpixel_width] y1);
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
    endtask

    // Task: read next pixel
    task read_pixel();
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    endtask

    // Task: compute expected Bresenham line points
    // Returns number of points and fills expected arrays
    task compute_bresenham_line(
        input signed [point_width-1:-subpixel_width] x0_fp,
        input signed [point_width-1:-subpixel_width] y0_fp,
        input signed [point_width-1:-subpixel_width] x1_fp,
        input signed [point_width-1:-subpixel_width] y1_fp,
        output integer points[][2],
        output integer num_points,
        output integer x_major_exp
    );
        integer x0, y0, x1, y1;
        integer dx, dy;
        integer sx, sy;
        integer err, e2;
        integer x, y;
        integer count;
        integer temp_arr[][2];
        integer max_points;

        x0 = get_int(x0_fp);
        y0 = get_int(y0_fp);
        x1 = get_int(x1_fp);
        y1 = get_int(y1_fp);

        dx = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        dy = (y1 > y0) ? (y1 - y0) : (y0 - y1);

        if (dx >= dy)
            x_major_exp = 1;
        else
            x_major_exp = 0;

        sx = (x0 < x1) ? 1 : -1;
        sy = (y0 < y1) ? 1 : -1;

        if (dx >= dy)
            err = dx;
        else
            err = -dy;

        max_points = dx + dy + 2;
        temp_arr = new[max_points];
        count = 0;
        x = x0;
        y = y0;

        while (1) begin
            temp_arr[count][0] = x;
            temp_arr[count][1] = y;
            count = count + 1;

            if (x == x1 && y == y1)
                break;

            e2 = err;
            if (e2 > -dx) begin
                err = err - dy;
                x = x + sx;
            end
            if (e2 < dy) begin
                err = err + dx;
                y = y + sy;
            end
        end

        num_points = count;
        points = new[num_points];
        for (i = 0; i < num_points; i = i + 1) begin
            points[i][0] = temp_arr[i][0];
            points[i][1] = temp_arr[i][1];
        end
    endtask

    // Task: run a complete line drawing test
    task test_line(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1,
        input string test_name
    );
        integer exp_points[][2];
        integer num_exp;
        integer exp_x_major;
        integer x0_int, y0_int, x1_int, y1_int;
        integer major_val, minor_val;
        integer exp_major, exp_minor;
        integer inside;
        integer prev_outside;
        integer read_requested;
        integer exp_valid;
        integer idx;
        integer done;

        x0_int = get_int(x0);
        y0_int = get_int(y0);
        x1_int = get_int(x1);
        y1_int = get_int(y1);

        compute_bresenham_line(x0, y0, x1, y1, exp_points, num_exp, exp_x_major);

        // Start drawing
        start_draw(x0, y0, x1, y1);

        // Check busy_o goes high after draw_line_i
        @(posedge clk_i);
        #1;
        if (busy_o !== 1'b1) begin
            $fatal(1, "[REQ_WAIT_STATE] FAIL: %s - busy_o should be 1 after draw_line_i", test_name);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "[REQ_WAIT_STATE] FAIL: %s - valid_o should be 0 after draw_line_i", test_name);
        end

        // Wait for line_prep_state and line_state to complete
        // After line_state, module goes to raster_state
        // We need to wait until valid_o is potentially asserted
        wait_cycles(2); // line_prep_state + line_state

        // Check x_major_o
        if (x_major_o !== exp_x_major) begin
            $fatal(1, "[REQ_LINE_PREP] FAIL: %s - x_major_o expected %d, got %d", test_name, exp_x_major, x_major_o);
        end

        // Now we are in raster_state
        // Read pixels one by one
        idx = 0;
        done = 0;
        prev_outside = 0;

        while (!done) begin
            // Check if current point is inside screen
            if (x_major_o) begin
                major_val = major_o;
                minor_val = minor_o;
            end else begin
                major_val = minor_o;
                minor_val = major_o;
            end
            inside = is_inside(major_val, minor_val);

            // Determine expected valid based on spec
            read_requested = 0;
            if (idx < num_exp) begin
                if (x_major_o) begin
                    exp_major = exp_points[idx][0];
                    exp_minor = exp_points[idx][1];
                end else begin
                    exp_major = exp_points[idx][1];
                    exp_minor = exp_points[idx][0];
                end

                // Check coordinates match
                if (major_o !== exp_major) begin
                    $fatal(1, "[REQ_RASTER_STEP] FAIL: %s - pixel %d major_o expected %d, got %d",
                           test_name, idx, exp_major, major_o);
                end
                if (minor_o !== exp_minor) begin
                    $fatal(1, "[REQ_RASTER_STEP] FAIL: %s - pixel %d minor_o expected %d, got %d",
                           test_name, idx, exp_minor, minor_o);
                end
            end

            // Read pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;

            // After read, check valid_o
            // valid_o should be 1 if current point is inside screen
            // or if previous point was outside (to allow first inside point)
            if (inside || prev_outside) begin
                if (valid_o !== 1'b1 && idx < num_exp) begin
                    $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: %s - pixel %d valid_o should be 1 (inside=%d, prev_outside=%d)",
                           test_name, idx, inside, prev_outside);
                end
            end else begin
                if (valid_o !== 1'b0) begin
                    $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: %s - pixel %d valid_o should be 0 for outside point",
                           test_name, idx);
                end
            end

            prev_outside = !inside;
            idx = idx + 1;

            // Check if done
            if (idx >= num_exp) begin
                // Should transition to wait_state soon
                wait_cycles(1);
                if (busy_o !== 1'b0) begin
                    // May need more cycles
                    wait_cycles(2);
                end
                if (busy_o !== 1'b0) begin
                    $fatal(1, "[REQ_RASTER_DONE] FAIL: %s - busy_o should be 0 after line complete", test_name);
                end
                if (valid_o !== 1'b0) begin
                    $fatal(1, "[REQ_RASTER_DONE] FAIL: %s - valid_o should be 0 after line complete", test_name);
                end
                done = 1;
            end
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        $display("Starting bresenham_line testbench...");

        // Initialize
        clk_i = 0;
        init_inputs();
        errors = 0;

        // ============================================
        // [REQ_RESET] Test reset behavior
        // ============================================
        $display("[REQ_RESET] Testing reset...");

        // Test reset_active
        rst_i = 1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        check_reset_state();
        @(posedge clk_i);
        #1;
        check_reset_state();

        // Test reset_release
        rst_i = 0;
        @(posedge clk_i);
        #1;
        check_reset_state();

        // Apply clean reset
        apply_reset();
        check_reset_state();

        $display("[REQ_RESET] Reset tests passed.");

        // ============================================
        // [REQ_WAIT_STATE] Test wait state behavior
        // ============================================
        $display("[REQ_WAIT_STATE] Testing wait state...");

        // Test that module stays idle without draw_line_i
        wait_cycles(5);
        if (busy_o !== 1'b0) begin
            $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o should be 0 in wait_state without draw_line_i");
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o should be 0 in wait_state");
        end

        // Test single point (corner case)
        $display("[REQ_WAIT_STATE] Testing single point...");
        test_line(16'sh00010000, 16'sh00020000, 16'sh00010000, 16'sh00020000, "single_point");

        // Test horizontal line
        $display("[REQ_WAIT_STATE] Testing horizontal line...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00050000, 16'sh00000000, "horizontal_line");

        // Test vertical line
        $display("[REQ_WAIT_STATE] Testing vertical line...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00000000, 16'sh00050000, "vertical_line");

        // Test x_normal (x0 < x1)
        $display("[REQ_WAIT_STATE] Testing x_normal...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00050000, 16'sh00030000, "x_normal");

        // Test x_reversed (x0 > x1)
        $display("[REQ_WAIT_STATE] Testing x_reversed...");
        test_line(16'sh00050000, 16'sh00000000, 16'sh00000000, 16'sh00030000, "x_reversed");

        // Test y_normal (y0 < y1)
        $display("[REQ_WAIT_STATE] Testing y_normal...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00030000, 16'sh00050000, "y_normal");

        // Test y_reversed (y0 > y1)
        $display("[REQ_WAIT_STATE] Testing y_reversed...");
        test_line(16'sh00000000, 16'sh00050000, 16'sh00030000, 16'sh00000000, "y_reversed");

        $display("[REQ_WAIT_STATE] Wait state tests passed.");

        // ============================================
        // [REQ_LINE_PREP] Test line preparation
        // ============================================
        $display("[REQ_LINE_PREP] Testing line preparation...");

        // Test x_major_selected (dx > dy)
        $display("[REQ_LINE_PREP] Testing x_major_selected...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh000A0000, 16'sh00030000, "x_major_selected");

        // Test y_major_selected (dy > dx)
        $display("[REQ_LINE_PREP] Testing y_major_selected...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00030000, 16'sh000A0000, "y_major_selected");

        // Test equal_axis_deltas (dx == dy)
        $display("[REQ_LINE_PREP] Testing equal_axis_deltas...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00050000, 16'sh00050000, "equal_axis_deltas");

        $display("[REQ_LINE_PREP] Line preparation tests passed.");

        // ============================================
        // [REQ_LINE_STATE_INIT] Test line state initialization
        // ============================================
        $display("[REQ_LINE_STATE_INIT] Testing line state initialization...");

        // Test x_major_init
        $display("[REQ_LINE_STATE_INIT] Testing x_major_init...");
        test_line(16'sh00020000, 16'sh00030000, 16'sh00080000, 16'sh00050000, "x_major_init");

        // Test y_major_init
        $display("[REQ_LINE_STATE_INIT] Testing y_major_init...");
        test_line(16'sh00020000, 16'sh00030000, 16'sh00040000, 16'sh00090000, "y_major_init");

        // Test left_inside (starting point inside screen)
        $display("[REQ_LINE_STATE_INIT] Testing left_inside...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00050000, 16'sh00030000, "left_inside");

        // Test left_outside (starting point outside screen - negative)
        // Note: The DUT uses integer parts; negative values are outside screen
        $display("[REQ_LINE_STATE_INIT] Testing left_outside...");
        test_line(-16'sh00010000, -16'sh00010000, 16'sh00050000, 16'sh00030000, "left_outside");

        $display("[REQ_LINE_STATE_INIT] Line state initialization tests passed.");

        // ============================================
        // [REQ_RASTER_VALIDITY] Test raster validity
        // ============================================
        $display("[REQ_RASTER_VALIDITY] Testing raster validity...");

        // Test read_inside
        $display("[REQ_RASTER_VALIDITY] Testing read_inside...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00030000, 16'sh00020000, "read_inside");

        // Test read_outside (line with points outside screen)
        $display("[REQ_RASTER_VALIDITY] Testing read_outside...");
        test_line(-16'sh00050000, -16'sh00050000, 16'sh00020000, 16'sh00020000, "read_outside");

        // Test prev_outside / prev_inside transitions
        $display("[REQ_RASTER_VALIDITY] Testing prev_outside/prev_inside...");
        test_line(-16'sh00010000, 16'sh00000000, 16'sh00050000, 16'sh00000000, "prev_transition");

        $display("[REQ_RASTER_VALIDITY] Raster validity tests passed.");

        // ============================================
        // [REQ_RASTER_STEP_POS_SLOPE] Test positive slope stepping
        // ============================================
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing positive slope stepping...");

        // Test pos_slope_x_major
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_x_major...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00080000, 16'sh00030000, "pos_slope_x_major");

        // Test pos_slope_y_major
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_y_major...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00030000, 16'sh00080000, "pos_slope_y_major");

        // Test pos_slope_inc_minor (steep slope where minor increments often)
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_inc_minor...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00050000, 16'sh00040000, "pos_slope_inc_minor");

        // Test pos_slope_no_inc_minor (shallow slope where minor rarely increments)
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_no_inc_minor...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00080000, 16'sh00010000, "pos_slope_no_inc_minor");

        $display("[REQ_RASTER_STEP_POS_SLOPE] Positive slope stepping tests passed.");

        // ============================================
        // [REQ_RASTER_STEP_NEG_SLOPE] Test negative slope stepping
        // ============================================
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing negative slope stepping...");

        // Test neg_slope_x_major
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_x_major...");
        test_line(16'sh00000000, 16'sh00050000, 16'sh00080000, 16'sh00000000, "neg_slope_x_major");

        // Test neg_slope_y_major
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_y_major...");
        test_line(16'sh00000000, 16'sh00080000, 16'sh00030000, 16'sh00000000, "neg_slope_y_major");

        // Test neg_slope_inc_minor
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_inc_minor...");
        test_line(16'sh00000000, 16'sh00050000, 16'sh00050000, 16'sh00000000, "neg_slope_inc_minor");

        // Test neg_slope_no_inc_minor
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_no_inc_minor...");
        test_line(16'sh00000000, 16'sh00030000, 16'sh00080000, 16'sh00020000, "neg_slope_no_inc_minor");

        $display("[REQ_RASTER_STEP_NEG_SLOPE] Negative slope stepping tests passed.");

        // ============================================
        // [REQ_RASTER_DONE] Test line completion
        // ============================================
        $display("[REQ_RASTER_DONE] Testing line completion...");

        // Test line_complete
        $display("[REQ_RASTER_DONE] Testing line_complete...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00030000, 16'sh00020000, "line_complete");

        // Test line_complete_no_read (line completes without reading all pixels)
        $display("[REQ_RASTER_DONE] Testing line_complete_no_read...");
        begin
            integer x0_int, y0_int, x1_int, y1_int;
            x0_int = 0;
            y0_int = 0;
            x1_int = 3;
            y1_int = 2;

            start_draw(16'sh00000000, 16'sh00000000, 16'sh00030000, 16'sh00020000);

            // Wait for line to complete without reading
            wait_cycles(20);

            if (busy_o !== 1'b0) begin
                $fatal(1, "[REQ_RASTER_DONE] FAIL: line_complete_no_read - busy_o should be 0 after line complete");
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "[REQ_RASTER_DONE] FAIL: line_complete_no_read - valid_o should be 0 after line complete");
            end
        end

        $display("[REQ_RASTER_DONE] Line completion tests passed.");

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Testing additional corner cases...");

        // Test with subpixel precision (fractional parts)
        $display("Testing subpixel precision...");
        test_line(16'sh00008000, 16'sh00008000, 16'sh00050000, 16'sh00030000, "subpixel_precision");

        // Test line from right to left (x_reversed with negative slope)
        $display("Testing right-to-left negative slope...");
        test_line(16'sh00080000, 16'sh00050000, 16'sh00000000, 16'sh00000000, "right_to_left_neg");

        // Test line from bottom to top (y_reversed with positive slope)
        $display("Testing bottom-to-top...");
        test_line(16'sh00000000, 16'sh00080000, 16'sh00050000, 16'sh00000000, "bottom_to_top");

        // Test very long line
        $display("Testing long line...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00140000, 16'sh000A0000, "long_line");

        // Test line at screen boundary
        $display("Testing screen boundary...");
        test_line(16'sh00000000, 16'sh00000000, 16'sh00FF0000, 16'sh00000000, "screen_boundary");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
