// Self-checking testbench for bresenham_line module
// Tests all specification behaviors and corner cases
// Compatible with Icarus Verilog -g2012

module tb_bresenham_line;

    // DUT parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    parameter FP_WIDTH = point_width + subpixel_width;
    parameter wait_state = 0, line_prep_state = 1, line_state = 2, raster_state = 3;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // DUT inputs - use flat vectors matching DUT port width
    reg signed [FP_WIDTH-1:0] pixel0_x_i;
    reg signed [FP_WIDTH-1:0] pixel0_y_i;
    reg signed [FP_WIDTH-1:0] pixel1_x_i;
    reg signed [FP_WIDTH-1:0] pixel1_y_i;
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

    // Test control variables
    integer test_num;
    integer errors;
    integer pixel_count;
    integer expected_major;
    integer expected_minor;
    integer expected_valid;
    integer expected_busy;
    integer expected_x_major;
    integer loop_i;
    integer loop_j;

    // Maximum number of points for any line (safety limit)
    parameter MAX_POINTS = 1024;

    // Expected points storage
    integer exp_points_x [0:MAX_POINTS-1];
    integer exp_points_y [0:MAX_POINTS-1];
    integer num_exp_points;
    integer exp_x_major_flag;

    // Helper function: extract integer part from fixed-point flat vector
    // The fixed-point value has subpixel_width fractional bits in lower bits
    function integer get_int(input signed [FP_WIDTH-1:0] val);
        reg signed [FP_WIDTH-1:0] temp;
        begin
            temp = val;
            // Arithmetic right shift by subpixel_width to get integer part
            get_int = temp >>> subpixel_width;
        end
    endfunction

    // Helper function: create fixed-point value from integer
    function signed [FP_WIDTH-1:0] make_fp(input integer int_val);
        reg signed [FP_WIDTH-1:0] result;
        begin
            result = int_val;
            result = result << subpixel_width;
            make_fp = result;
        end
    endfunction

    // Helper function: check if point is inside screen (0 to 2^point_width-1)
    function integer is_inside(input integer x, input integer y);
        integer max_val;
        begin
            max_val = (1 << point_width) - 1;
            if (x >= 0 && x <= max_val && y >= 0 && y <= max_val)
                is_inside = 1;
            else
                is_inside = 0;
        end
    endfunction

    // Task: apply reset
    task apply_reset;
        begin
            rst_i = 1;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask

    // Task: check reset state
    task check_reset_state;
        begin
            if (busy_o !== 1'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: busy_o should be 0 after reset, got %b", busy_o);
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: valid_o should be 0 after reset, got %b", valid_o);
            end
            if (x_major_o !== 1'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: x_major_o should be 0 after reset, got %b", x_major_o);
            end
        end
    endtask

    // Task: initialize inputs to default
    task init_inputs;
        begin
            pixel0_x_i = {FP_WIDTH{1'b0}};
            pixel0_y_i = {FP_WIDTH{1'b0}};
            pixel1_x_i = {FP_WIDTH{1'b0}};
            pixel1_y_i = {FP_WIDTH{1'b0}};
            draw_line_i = 0;
            read_pixel_i = 0;
        end
    endtask

    // Task: wait for specific number of cycles
    task wait_cycles(input integer n);
        integer cnt;
        begin
            cnt = 0;
            while (cnt < n) begin
                @(posedge clk_i);
                cnt = cnt + 1;
            end
            #1;
        end
    endtask

    // Task: start drawing a line
    task start_draw(input signed [FP_WIDTH-1:0] x0,
                    input signed [FP_WIDTH-1:0] y0,
                    input signed [FP_WIDTH-1:0] x1,
                    input signed [FP_WIDTH-1:0] y1);
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask

    // Task: read next pixel
    task read_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask

    // Task: compute expected Bresenham line points
    // Stores results in global arrays exp_points_x, exp_points_y and sets num_exp_points, exp_x_major_flag
    task compute_bresenham_line(
        input signed [FP_WIDTH-1:0] x0_fp,
        input signed [FP_WIDTH-1:0] y0_fp,
        input signed [FP_WIDTH-1:0] x1_fp,
        input signed [FP_WIDTH-1:0] y1_fp
    );
        integer x0, y0, x1, y1;
        integer dx, dy;
        integer sx, sy;
        integer err, e2;
        integer x, y;
        integer count;
        integer done_flag;
        integer abs_dx, abs_dy;
    begin
        x0 = get_int(x0_fp);
        y0 = get_int(y0_fp);
        x1 = get_int(x1_fp);
        y1 = get_int(y1_fp);

        // Calculate absolute differences
        if (x1 > x0)
            abs_dx = x1 - x0;
        else
            abs_dx = x0 - x1;

        if (y1 > y0)
            abs_dy = y1 - y0;
        else
            abs_dy = y0 - y1;

        // Determine major axis
        if (abs_dx >= abs_dy)
            exp_x_major_flag = 1;
        else
            exp_x_major_flag = 0;

        // Determine step directions
        if (x0 < x1)
            sx = 1;
        else
            sx = -1;

        if (y0 < y1)
            sy = 1;
        else
            sy = -1;

        // Initialize error term
        if (abs_dx >= abs_dy)
            err = abs_dx;
        else
            err = -abs_dy;

        count = 0;
        x = x0;
        y = y0;
        done_flag = 0;

        while (done_flag == 0) begin
            if (count >= MAX_POINTS) begin
                $fatal(1, "FAIL: Exceeded maximum points in compute_bresenham_line");
            end
            exp_points_x[count] = x;
            exp_points_y[count] = y;
            count = count + 1;

            if (x == x1 && y == y1)
                done_flag = 1;
            else begin
                e2 = err;
                if (e2 > -abs_dx) begin
                    err = err - abs_dy;
                    x = x + sx;
                end
                if (e2 < abs_dy) begin
                    err = err + abs_dx;
                    y = y + sy;
                end
            end
        end

        num_exp_points = count;
    end
    endtask

    // Task: run a complete line drawing test
    task test_line(
        input signed [FP_WIDTH-1:0] x0,
        input signed [FP_WIDTH-1:0] y0,
        input signed [FP_WIDTH-1:0] x1,
        input signed [FP_WIDTH-1:0] y1,
        input string test_name
    );
        integer x0_int, y0_int, x1_int, y1_int;
        integer major_val, minor_val;
        integer exp_major, exp_minor;
        integer inside;
        integer prev_outside;
        integer exp_valid;
        integer idx;
        integer done;
        integer wait_cnt;
        integer inside_check;
    begin
        x0_int = get_int(x0);
        y0_int = get_int(y0);
        x1_int = get_int(x1);
        y1_int = get_int(y1);

        compute_bresenham_line(x0, y0, x1, y1);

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
        wait_cycles(2);

        // Check x_major_o
        if (x_major_o !== exp_x_major_flag) begin
            $fatal(1, "[REQ_LINE_PREP] FAIL: %s - x_major_o expected %d, got %d", test_name, exp_x_major_flag, x_major_o);
        end

        // Now we are in raster_state
        // Read pixels one by one
        idx = 0;
        done = 0;
        prev_outside = 0;

        while (done == 0) begin
            // Check if current point is inside screen
            if (x_major_o == 1) begin
                major_val = major_o;
                minor_val = minor_o;
            end else begin
                major_val = minor_o;
                minor_val = major_o;
            end
            inside = is_inside(major_val, minor_val);

            // Determine expected coordinates
            if (idx < num_exp_points) begin
                if (x_major_o == 1) begin
                    exp_major = exp_points_x[idx];
                    exp_minor = exp_points_y[idx];
                end else begin
                    exp_major = exp_points_y[idx];
                    exp_minor = exp_points_x[idx];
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
            inside_check = (inside == 1) || (prev_outside == 1);
            if (inside_check == 1) begin
                if (valid_o !== 1'b1 && idx < num_exp_points) begin
                    $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: %s - pixel %d valid_o should be 1 (inside=%d, prev_outside=%d)",
                           test_name, idx, inside, prev_outside);
                end
            end else begin
                if (valid_o !== 1'b0) begin
                    $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: %s - pixel %d valid_o should be 0 for outside point",
                           test_name, idx);
                end
            end

            // Update prev_outside
            if (inside == 0)
                prev_outside = 1;
            else
                prev_outside = 0;

            idx = idx + 1;

            // Check if done
            if (idx >= num_exp_points) begin
                // Should transition to wait_state soon
                wait_cnt = 0;
                while (busy_o !== 1'b0 && wait_cnt < 10) begin
                    wait_cycles(1);
                    wait_cnt = wait_cnt + 1;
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
        test_line(make_fp(1), make_fp(2), make_fp(1), make_fp(2), "single_point");

        // Test horizontal line
        $display("[REQ_WAIT_STATE] Testing horizontal line...");
        test_line(make_fp(0), make_fp(0), make_fp(5), make_fp(0), "horizontal_line");

        // Test vertical line
        $display("[REQ_WAIT_STATE] Testing vertical line...");
        test_line(make_fp(0), make_fp(0), make_fp(0), make_fp(5), "vertical_line");

        // Test x_normal (x0 < x1)
        $display("[REQ_WAIT_STATE] Testing x_normal...");
        test_line(make_fp(0), make_fp(0), make_fp(5), make_fp(3), "x_normal");

        // Test x_reversed (x0 > x1)
        $display("[REQ_WAIT_STATE] Testing x_reversed...");
        test_line(make_fp(5), make_fp(0), make_fp(0), make_fp(3), "x_reversed");

        // Test y_normal (y0 < y1)
        $display("[REQ_WAIT_STATE] Testing y_normal...");
        test_line(make_fp(0), make_fp(0), make_fp(3), make_fp(5), "y_normal");

        // Test y_reversed (y0 > y1)
        $display("[REQ_WAIT_STATE] Testing y_reversed...");
        test_line(make_fp(0), make_fp(5), make_fp(3), make_fp(0), "y_reversed");

        $display("[REQ_WAIT_STATE] Wait state tests passed.");

        // ============================================
        // [REQ_LINE_PREP] Test line preparation
        // ============================================
        $display("[REQ_LINE_PREP] Testing line preparation...");

        // Test x_major_selected (dx > dy)
        $display("[REQ_LINE_PREP] Testing x_major_selected...");
        test_line(make_fp(0), make_fp(0), make_fp(10), make_fp(3), "x_major_selected");

        // Test y_major_selected (dy > dx)
        $display("[REQ_LINE_PREP] Testing y_major_selected...");
        test_line(make_fp(0), make_fp(0), make_fp(3), make_fp(10), "y_major_selected");

        // Test equal_axis_deltas (dx == dy)
        $display("[REQ_LINE_PREP] Testing equal_axis_deltas...");
        test_line(make_fp(0), make_fp(0), make_fp(5), make_fp(5), "equal_axis_deltas");

        $display("[REQ_LINE_PREP] Line preparation tests passed.");

        // ============================================
        // [REQ_LINE_STATE_INIT] Test line state initialization
        // ============================================
        $display("[REQ_LINE_STATE_INIT] Testing line state initialization...");

        // Test x_major_init
        $display("[REQ_LINE_STATE_INIT] Testing x_major_init...");
        test_line(make_fp(2), make_fp(3), make_fp(8), make_fp(5), "x_major_init");

        // Test y_major_init
        $display("[REQ_LINE_STATE_INIT] Testing y_major_init...");
        test_line(make_fp(2), make_fp(3), make_fp(4), make_fp(9), "y_major_init");

        // Test left_inside (starting point inside screen)
        $display("[REQ_LINE_STATE_INIT] Testing left_inside...");
        test_line(make_fp(0), make_fp(0), make_fp(5), make_fp(3), "left_inside");

        // Test left_outside (starting point outside screen - negative)
        $display("[REQ_LINE_STATE_INIT] Testing left_outside...");
        test_line(make_fp(-1), make_fp(-1), make_fp(5), make_fp(3), "left_outside");

        $display("[REQ_LINE_STATE_INIT] Line state initialization tests passed.");

        // ============================================
        // [REQ_RASTER_VALIDITY] Test raster validity
        // ============================================
        $display("[REQ_RASTER_VALIDITY] Testing raster validity...");

        // Test read_inside
        $display("[REQ_RASTER_VALIDITY] Testing read_inside...");
        test_line(make_fp(0), make_fp(0), make_fp(3), make_fp(2), "read_inside");

        // Test read_outside (line with points outside screen)
        $display("[REQ_RASTER_VALIDITY] Testing read_outside...");
        test_line(make_fp(-5), make_fp(-5), make_fp(2), make_fp(2), "read_outside");

        // Test prev_outside / prev_inside transitions
        $display("[REQ_RASTER_VALIDITY] Testing prev_outside/prev_inside...");
        test_line(make_fp(-1), make_fp(0), make_fp(5), make_fp(0), "prev_transition");

        $display("[REQ_RASTER_VALIDITY] Raster validity tests passed.");

        // ============================================
        // [REQ_RASTER_STEP_POS_SLOPE] Test positive slope stepping
        // ============================================
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing positive slope stepping...");

        // Test pos_slope_x_major
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_x_major...");
        test_line(make_fp(0), make_fp(0), make_fp(8), make_fp(3), "pos_slope_x_major");

        // Test pos_slope_y_major
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_y_major...");
        test_line(make_fp(0), make_fp(0), make_fp(3), make_fp(8), "pos_slope_y_major");

        // Test pos_slope_inc_minor (steep slope where minor increments often)
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_inc_minor...");
        test_line(make_fp(0), make_fp(0), make_fp(5), make_fp(4), "pos_slope_inc_minor");

        // Test pos_slope_no_inc_minor (shallow slope where minor rarely increments)
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing pos_slope_no_inc_minor...");
        test_line(make_fp(0), make_fp(0), make_fp(8), make_fp(1), "pos_slope_no_inc_minor");

        $display("[REQ_RASTER_STEP_POS_SLOPE] Positive slope stepping tests passed.");

        // ============================================
        // [REQ_RASTER_STEP_NEG_SLOPE] Test negative slope stepping
        // ============================================
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing negative slope stepping...");

        // Test neg_slope_x_major
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_x_major...");
        test_line(make_fp(0), make_fp(5), make_fp(8), make_fp(0), "neg_slope_x_major");

        // Test neg_slope_y_major
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_y_major...");
        test_line(make_fp(0), make_fp(8), make_fp(3), make_fp(0), "neg_slope_y_major");

        // Test neg_slope_inc_minor
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_inc_minor...");
        test_line(make_fp(0), make_fp(5), make_fp(5), make_fp(0), "neg_slope_inc_minor");

        // Test neg_slope_no_inc_minor
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing neg_slope_no_inc_minor...");
        test_line(make_fp(0), make_fp(3), make_fp(8), make_fp(2), "neg_slope_no_inc_minor");

        $display("[REQ_RASTER_STEP_NEG_SLOPE] Negative slope stepping tests passed.");

        // ============================================
        // [REQ_RASTER_DONE] Test line completion
        // ============================================
        $display("[REQ_RASTER_DONE] Testing line completion...");

        // Test line_complete
        $display("[REQ_RASTER_DONE] Testing line_complete...");
        test_line(make_fp(0), make_fp(0), make_fp(3), make_fp(2), "line_complete");

        // Test line_complete_no_read (line completes without reading all pixels)
        $display("[REQ_RASTER_DONE] Testing line_complete_no_read...");
        begin
            integer wait_cnt2;
            start_draw(make_fp(0), make_fp(0), make_fp(3), make_fp(2));

            // Wait for line to complete without reading
            wait_cnt2 = 0;
            while (busy_o !== 1'b0 && wait_cnt2 < 50) begin
                wait_cycles(1);
                wait_cnt2 = wait_cnt2 + 1;
            end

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
        begin
            reg signed [FP_WIDTH-1:0] x0_sp, y0_sp, x1_sp, y1_sp;
            x0_sp = make_fp(0) + (1 << (subpixel_width - 1));
            y0_sp = make_fp(0) + (1 << (subpixel_width - 1));
            x1_sp = make_fp(5);
            y1_sp = make_fp(3);
            test_line(x0_sp, y0_sp, x1_sp, y1_sp, "subpixel_precision");
        end

        // Test line from right to left (x_reversed with negative slope)
        $display("Testing right-to-left negative slope...");
        test_line(make_fp(8), make_fp(5), make_fp(0), make_fp(0), "right_to_left_neg");

        // Test line from bottom to top (y_reversed with positive slope)
        $display("Testing bottom-to-top...");
        test_line(make_fp(0), make_fp(8), make_fp(5), make_fp(0), "bottom_to_top");

        // Test very long line
        $display("Testing long line...");
        test_line(make_fp(0), make_fp(0), make_fp(20), make_fp(10), "long_line");

        // Test line at screen boundary
        $display("Testing screen boundary...");
        test_line(make_fp(0), make_fp(0), make_fp(255), make_fp(0), "screen_boundary");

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
