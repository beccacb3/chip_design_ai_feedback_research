// Self-checking testbench for bresenham_line module
// Tests all specification behaviors and corner cases
// Compatible with Icarus Verilog -g2012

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

    // Helper function: extract integer part from fixed-point
    function automatic signed [point_width-1:0] int_part(input signed [point_width-1:-subpixel_width] val);
        int_part = val[point_width-1:0];
    endfunction

    // Helper function: check if point is inside screen (0 to 2^point_width-1)
    function automatic integer is_inside(input signed [point_width-1:0] x, input signed [point_width-1:0] y);
        is_inside = (x >= 0) && (x < (1 << point_width)) && (y >= 0) && (y < (1 << point_width));
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask

    // Task: wait for specified number of clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge clk_i);
        end
        #1;
    endtask

    // Task: initiate draw_line and wait for busy to go high
    task automatic start_draw(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1
    );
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
    task automatic read_pixel;
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    endtask

    // =========================================================================
    // Test: [REQ_RESET] reset_active
    // =========================================================================
    task automatic test_reset_active;
        $display("[REQ_RESET] Testing reset_active...");
        apply_reset();

        // After reset, check outputs are default
        if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 after reset");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 after reset");
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 after reset");
        if (major_o !== 0) $fatal(1, "FAIL: [REQ_RESET] major_o not 0 after reset");
        if (minor_o !== 0) $fatal(1, "FAIL: [REQ_RESET] minor_o not 0 after reset");

        // Start a draw operation
        start_draw(32'h00010000, 32'h00010000, 32'h00050000, 32'h00050000);
        wait_cycles(1);
        if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] busy_o not 1 after draw_line_i");

        // Assert reset while busy
        rst_i = 1;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;

        // Check all outputs reset
        if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 after reset during operation");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 after reset during operation");
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 after reset during operation");
        if (major_o !== 0) $fatal(1, "FAIL: [REQ_RESET] major_o not 0 after reset during operation");
        if (minor_o !== 0) $fatal(1, "FAIL: [REQ_RESET] minor_o not 0 after reset during operation");

        $display("[REQ_RESET] reset_active PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_RESET] reset_release
    // =========================================================================
    task automatic test_reset_release;
        $display("[REQ_RESET] Testing reset_release...");
        apply_reset();

        // After reset release, module should be in wait_state and idle
        if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 after reset release");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 after reset release");

        // Should be able to start a new draw
        start_draw(32'h00020000, 32'h00020000, 32'h00080000, 32'h00080000);
        wait_cycles(1);
        if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] Module not responsive after reset release");

        $display("[REQ_RESET] reset_release PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_WAIT_STATE] draw_started
    // =========================================================================
    task automatic test_wait_state_draw_started;
        $display("[REQ_WAIT_STATE] Testing draw_started...");
        apply_reset();

        // Module should be idle
        if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o not 0 in wait_state");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o not 0 in wait_state");

        // Start draw
        start_draw(32'h00030000, 32'h00030000, 32'h000A0000, 32'h000A0000);
        @(posedge clk_i);
        #1;

        // busy_o should be asserted
        if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o not asserted after draw_line_i");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o not cleared after draw_line_i");

        $display("[REQ_WAIT_STATE] draw_started PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_WAIT_STATE] x_reversed, x_normal
    // =========================================================================
    task automatic test_wait_state_x_order;
        $display("[REQ_WAIT_STATE] Testing x_reversed and x_normal...");
        apply_reset();

        // Test x_normal: x0 < x1
        start_draw(32'h00010000, 32'h00010000, 32'h00050000, 32'h00010000);
        wait_cycles(3); // Move to line_state or raster_state
        // Check x_major_o (should be 1 since xdiff > ydiff)
        if (x_major_o !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o not 1 for horizontal line");

        // Read pixels until done
        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        // Test x_reversed: x0 > x1
        apply_reset();
        start_draw(32'h00050000, 32'h00010000, 32'h00010000, 32'h00010000);
        wait_cycles(3);
        if (x_major_o !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o not 1 for reversed horizontal line");

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_WAIT_STATE] x_reversed and x_normal PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_WAIT_STATE] y_reversed, y_normal
    // =========================================================================
    task automatic test_wait_state_y_order;
        $display("[REQ_WAIT_STATE] Testing y_reversed and y_normal...");
        apply_reset();

        // Test y_normal: y0 < y1, vertical line
        start_draw(32'h00010000, 32'h00010000, 32'h00010000, 32'h00050000);
        wait_cycles(3);
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o not 0 for vertical line");

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        // Test y_reversed: y0 > y1
        apply_reset();
        start_draw(32'h00010000, 32'h00050000, 32'h00010000, 32'h00010000);
        wait_cycles(3);
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o not 0 for reversed vertical line");

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_WAIT_STATE] y_reversed and y_normal PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_WAIT_STATE] horizontal_line
    // =========================================================================
    task automatic test_wait_state_horizontal;
        reg signed [point_width-1:0] expected_minor;
        $display("[REQ_WAIT_STATE] Testing horizontal_line...");
        apply_reset();

        start_draw(32'h00020000, 32'h00030000, 32'h00080000, 32'h00030000);
        wait_cycles(3);
        if (x_major_o !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o not 1 for horizontal line");

        // Collect all pixels
        expected_minor = int_part(32'h00030000);
        while (busy_o) begin
            if (valid_o) begin
                // For horizontal line, minor_o should be constant (y)
                if (minor_o !== expected_minor) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o not constant for horizontal line");
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end

        $display("[REQ_WAIT_STATE] horizontal_line PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_WAIT_STATE] vertical_line
    // =========================================================================
    task automatic test_wait_state_vertical;
        reg signed [point_width-1:0] expected_minor;
        $display("[REQ_WAIT_STATE] Testing vertical_line...");
        apply_reset();

        start_draw(32'h00040000, 32'h00020000, 32'h00040000, 32'h00090000);
        wait_cycles(3);
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o not 0 for vertical line");

        expected_minor = int_part(32'h00040000);
        while (busy_o) begin
            if (valid_o) begin
                // For vertical line, minor_o should be constant (x)
                if (minor_o !== expected_minor) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o not constant for vertical line");
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end

        $display("[REQ_WAIT_STATE] vertical_line PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_WAIT_STATE] single_point
    // =========================================================================
    task automatic test_wait_state_single_point;
        integer pixel_count;
        $display("[REQ_WAIT_STATE] Testing single_point...");
        apply_reset();

        start_draw(32'h00050000, 32'h00050000, 32'h00050000, 32'h00050000);
        wait_cycles(3);

        // Should produce exactly one valid pixel
        pixel_count = 0;
        while (busy_o) begin
            if (valid_o) begin
                pixel_count = pixel_count + 1;
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end

        if (pixel_count !== 1) $fatal(1, "FAIL: [REQ_WAIT_STATE] single_point did not produce exactly 1 pixel");

        $display("[REQ_WAIT_STATE] single_point PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_LINE_PREP] x_major_selected
    // =========================================================================
    task automatic test_line_prep_x_major;
        $display("[REQ_LINE_PREP] Testing x_major_selected...");
        apply_reset();

        // xdiff > ydiff
        start_draw(32'h00010000, 32'h00010000, 32'h000A0000, 32'h00030000);
        wait_cycles(3);
        if (x_major_o !== 1'b1) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o not 1 when xdiff > ydiff");

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_LINE_PREP] x_major_selected PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_LINE_PREP] y_major_selected
    // =========================================================================
    task automatic test_line_prep_y_major;
        $display("[REQ_LINE_PREP] Testing y_major_selected...");
        apply_reset();

        // ydiff > xdiff
        start_draw(32'h00010000, 32'h00010000, 32'h00030000, 32'h000A0000);
        wait_cycles(3);
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o not 0 when ydiff > xdiff");

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_LINE_PREP] y_major_selected PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_LINE_PREP] equal_axis_deltas
    // =========================================================================
    task automatic test_line_prep_equal_deltas;
        $display("[REQ_LINE_PREP] Testing equal_axis_deltas...");
        apply_reset();

        // xdiff == ydiff (diagonal)
        start_draw(32'h00010000, 32'h00010000, 32'h00050000, 32'h00050000);
        wait_cycles(3);
        // When equal, spec says: if xdiff > ydiff -> X major, else Y major
        // Since xdiff == ydiff, condition "xdiff > ydiff" is false, so Y major
        if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o not 0 when xdiff == ydiff");

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_LINE_PREP] equal_axis_deltas PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_LINE_STATE_INIT] x_major_init
    // =========================================================================
    task automatic test_line_state_x_major_init;
        $display("[REQ_LINE_STATE_INIT] Testing x_major_init...");
        apply_reset();

        // x_major line: x0=1.0, y0=2.0, x1=5.0, y1=3.0
        start_draw(32'h00010000, 32'h00020000, 32'h00050000, 32'h00030000);
        wait_cycles(3); // Should be in raster_state now

        // First valid pixel should be left_pixel (1,2)
        if (valid_o) begin
            if (major_o !== 1) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: major_o not initialized to left_pixel_x");
            if (minor_o !== 2) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: minor_o not initialized to left_pixel_y");
        end else begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: valid_o not asserted for first pixel");
        end

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_LINE_STATE_INIT] x_major_init PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_LINE_STATE_INIT] y_major_init
    // =========================================================================
    task automatic test_line_state_y_major_init;
        $display("[REQ_LINE_STATE_INIT] Testing y_major_init...");
        apply_reset();

        // y_major line: x0=2.0, y0=1.0, x1=3.0, y1=5.0
        start_draw(32'h00020000, 32'h00010000, 32'h00030000, 32'h00050000);
        wait_cycles(3);

        if (valid_o) begin
            // For y_major: major_o = left_pixel_y, minor_o = left_pixel_x
            if (major_o !== 1) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: major_o not initialized to left_pixel_y");
            if (minor_o !== 2) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: minor_o not initialized to left_pixel_x");
        end else begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: valid_o not asserted for first pixel");
        end

        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_LINE_STATE_INIT] y_major_init PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_LINE_STATE_INIT] left_inside, left_outside
    // =========================================================================
    task automatic test_line_state_screen_check;
        $display("[REQ_LINE_STATE_INIT] Testing left_inside and left_outside...");
        apply_reset();

        // left_inside: point (1,1) is inside screen
        start_draw(32'h00010000, 32'h00010000, 32'h00050000, 32'h00050000);
        wait_cycles(3);
        if (valid_o !== 1'b1) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside: valid_o not asserted for inside point");
        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        // left_outside: point (-1,-1) is outside screen
        apply_reset();
        start_draw(-32'h00010000, -32'h00010000, 32'h00050000, 32'h00050000);
        wait_cycles(3);
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside: valid_o asserted for outside point");
        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        $display("[REQ_LINE_STATE_INIT] left_inside and left_outside PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_RASTER_VALIDITY] read_inside, read_outside, prev_outside, prev_inside, read_not_requested
    // =========================================================================
    task automatic test_raster_validity;
        integer got_inside;
        integer loop_count;
        $display("[REQ_RASTER_VALIDITY] Testing raster validity conditions...");
        apply_reset();

        // Line from inside to inside
        start_draw(32'h00010000, 32'h00010000, 32'h00030000, 32'h00030000);
        wait_cycles(3);

        // First pixel should be valid (inside)
        if (valid_o !== 1'b1) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] First inside pixel not valid");

        // Read it
        read_pixel();
        wait_cycles(1);

        // Next pixel should be valid if read was requested
        if (valid_o !== 1'b1) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_inside: next pixel not valid after read");

        // Don't read, wait
        wait_cycles(1);
        // valid_o should remain high (read_not_requested, pixel stays valid)
        if (valid_o !== 1'b1) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_not_requested: valid_o deasserted without read");

        // Read to advance
        read_pixel();
        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        // Test line from outside to inside
        apply_reset();
        start_draw(-32'h00010000, -32'h00010000, 32'h00030000, 32'h00030000);
        wait_cycles(3);

        // First pixel outside, valid_o should be 0
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside: first outside pixel valid");

        // Read (even though not valid, read_pixel_i should advance state)
        read_pixel();
        wait_cycles(1);

        // Eventually we should get inside pixels
        got_inside = 0;
        for (loop_count = 0; loop_count < 20; loop_count = loop_count + 1) begin
            if (valid_o && is_inside(major_o, minor_o)) begin
                got_inside = 1;
                read_pixel();
            end else if (valid_o) begin
                read_pixel();
            end else begin
                wait_cycles(1);
            end
            if (!busy_o) begin
                loop_count = 20; // exit loop
            end
        end
        if (!got_inside) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Never got inside pixel from outside start");

        $display("[REQ_RASTER_VALIDITY] raster validity conditions PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major, pos_slope_y_major, pos_slope_inc_minor, pos_slope_no_inc_minor
    // =========================================================================
    task automatic test_raster_pos_slope;
        integer idx;
        integer expected_x [0:5];
        integer expected_y [0:5];
        integer expected_major_y [0:5];
        integer expected_minor_y [0:5];
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing positive slope rasterization...");
        apply_reset();

        // pos_slope_x_major: xdiff > ydiff, positive slope
        // Line from (1,1) to (6,3) -> dx=5, dy=2, slope=0.4
        start_draw(32'h00010000, 32'h00010000, 32'h00060000, 32'h00030000);
        wait_cycles(3);

        // Expected pixels (Bresenham):
        // (1,1), (2,1), (3,2), (4,2), (5,3), (6,3)
        expected_x[0] = 1; expected_y[0] = 1;
        expected_x[1] = 2; expected_y[1] = 1;
        expected_x[2] = 3; expected_y[2] = 2;
        expected_x[3] = 4; expected_y[3] = 2;
        expected_x[4] = 5; expected_y[4] = 3;
        expected_x[5] = 6; expected_y[5] = 3;
        idx = 0;

        while (busy_o) begin
            if (valid_o) begin
                if (idx < 6) begin
                    if (major_o !== expected_x[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: incorrect major_o");
                    if (minor_o !== expected_y[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: incorrect minor_o");
                    idx = idx + 1;
                end
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end
        if (idx != 6) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: incorrect pixel count");

        // pos_slope_y_major: ydiff > xdiff, positive slope
        apply_reset();
        start_draw(32'h00010000, 32'h00010000, 32'h00030000, 32'h00060000);
        wait_cycles(3);

        // Expected: (1,1), (1,2), (2,3), (2,4), (3,5), (3,6)
        expected_major_y[0] = 1; expected_minor_y[0] = 1;
        expected_major_y[1] = 2; expected_minor_y[1] = 1;
        expected_major_y[2] = 3; expected_minor_y[2] = 2;
        expected_major_y[3] = 4; expected_minor_y[3] = 2;
        expected_major_y[4] = 5; expected_minor_y[4] = 3;
        expected_major_y[5] = 6; expected_minor_y[5] = 3;
        idx = 0;

        while (busy_o) begin
            if (valid_o) begin
                if (idx < 6) begin
                    if (major_o !== expected_major_y[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: incorrect major_o");
                    if (minor_o !== expected_minor_y[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: incorrect minor_o");
                    idx = idx + 1;
                end
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end
        if (idx != 6) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: incorrect pixel count");

        $display("[REQ_RASTER_STEP_POS_SLOPE] positive slope rasterization PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major, neg_slope_x_major, neg_slope_inc_minor, neg_slope_no_inc_minor
    // =========================================================================
    task automatic test_raster_neg_slope;
        integer idx;
        integer expected_x_neg [0:5];
        integer expected_y_neg [0:5];
        integer expected_major_neg [0:4];
        integer expected_minor_neg [0:4];
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing negative slope rasterization...");
        apply_reset();

        // neg_slope_x_major: xdiff > ydiff, negative slope
        // Line from (1,5) to (6,2) -> dx=5, dy=-3
        start_draw(32'h00010000, 32'h00050000, 32'h00060000, 32'h00020000);
        wait_cycles(3);

        // Expected: (1,5), (2,4), (3,4), (4,3), (5,3), (6,2)
        expected_x_neg[0] = 1; expected_y_neg[0] = 5;
        expected_x_neg[1] = 2; expected_y_neg[1] = 4;
        expected_x_neg[2] = 3; expected_y_neg[2] = 4;
        expected_x_neg[3] = 4; expected_y_neg[3] = 3;
        expected_x_neg[4] = 5; expected_y_neg[4] = 3;
        expected_x_neg[5] = 6; expected_y_neg[5] = 2;
        idx = 0;

        while (busy_o) begin
            if (valid_o) begin
                if (idx < 6) begin
                    if (major_o !== expected_x_neg[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: incorrect major_o");
                    if (minor_o !== expected_y_neg[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: incorrect minor_o");
                    idx = idx + 1;
                end
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end
        if (idx != 6) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: incorrect pixel count");

        // neg_slope_y_major: ydiff > xdiff, negative slope
        // For y-major negative slope, major (y) decrements
        // Line from (1,5) to (3,1) -> dx=2, dy=-4
        apply_reset();
        start_draw(32'h00010000, 32'h00050000, 32'h00030000, 32'h00010000);
        wait_cycles(3);

        // Expected: major=y, minor=x. y goes from 5 down to 1
        // (1,5), (1,4), (2,3), (2,2), (3,1)
        expected_major_neg[0] = 5; expected_minor_neg[0] = 1;
        expected_major_neg[1] = 4; expected_minor_neg[1] = 1;
        expected_major_neg[2] = 3; expected_minor_neg[2] = 2;
        expected_major_neg[3] = 2; expected_minor_neg[3] = 2;
        expected_major_neg[4] = 1; expected_minor_neg[4] = 3;
        idx = 0;

        while (busy_o) begin
            if (valid_o) begin
                if (idx < 5) begin
                    if (major_o !== expected_major_neg[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: incorrect major_o");
                    if (minor_o !== expected_minor_neg[idx]) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: incorrect minor_o");
                    idx = idx + 1;
                end
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end
        if (idx != 5) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: incorrect pixel count");

        $display("[REQ_RASTER_STEP_NEG_SLOPE] negative slope rasterization PASSED");
    endtask

    // =========================================================================
    // Test: [REQ_RASTER_DONE] line_complete, line_complete_no_read
    // =========================================================================
    task automatic test_raster_done;
        integer loop_count;
        $display("[REQ_RASTER_DONE] Testing line completion...");
        apply_reset();

        // Short line
        start_draw(32'h00010000, 32'h00010000, 32'h00030000, 32'h00030000);
        wait_cycles(3);

        // Read all pixels
        while (busy_o) begin
            if (valid_o) read_pixel();
            else wait_cycles(1);
        end

        // After busy_o deasserts, valid_o should be 0
        if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: busy_o not deasserted");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o not cleared after completion");

        // Should be able to start new line
        start_draw(32'h00050000, 32'h00050000, 32'h00080000, 32'h00080000);
        wait_cycles(1);
        if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: cannot start new line after completion");

        // line_complete_no_read: let line complete without reading last pixel
        apply_reset();
        start_draw(32'h00010000, 32'h00010000, 32'h00020000, 32'h00020000);
        wait_cycles(3);

        // Don't read, just wait for busy to go low
        for (loop_count = 0; loop_count < 20; loop_count = loop_count + 1) begin
            if (!busy_o) begin
                loop_count = 20; // exit loop
            end else begin
                wait_cycles(1);
            end
        end
        if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: busy_o not deasserted");
        if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o not cleared");

        $display("[REQ_RASTER_DONE] line completion PASSED");
    endtask

    // =========================================================================
    // Additional comprehensive test: full Bresenham line verification
    // =========================================================================
    task automatic test_bresenham_algorithm;
        integer x0, y0, x1, y1;
        integer dx, dy, yi, xi, D, x, y;
        integer expected_pixels [0:199];
        integer expected_count;
        integer idx;
        integer i;
        $display("Testing full Bresenham algorithm on various lines...");
        apply_reset();

        // Test case 1: shallow positive slope
        start_draw(32'h00000000, 32'h00000000, 32'h000A0000, 32'h00030000);
        wait_cycles(3);

        // Software Bresenham to compute expected
        x0 = 0; y0 = 0; x1 = 10; y1 = 3;
        dx = x1 - x0;
        dy = y1 - y0;
        yi = 1;
        if (dy < 0) begin
            yi = -1;
            dy = -dy;
        end
        D = 2*dy - dx;
        y = y0;
        expected_count = 0;

        for (x = x0; x <= x1; x = x + 1) begin
            expected_pixels[expected_count] = x;
            expected_pixels[expected_count + 1] = y;
            expected_count = expected_count + 2;
            if (D > 0) begin
                y = y + yi;
                D = D + 2*(dy - dx);
            end else begin
                D = D + 2*dy;
            end
        end

        idx = 0;
        while (busy_o) begin
            if (valid_o) begin
                if (idx/2 < expected_count/2) begin
                    if (major_o !== expected_pixels[idx]) $fatal(1, "FAIL: Bresenham x_major: incorrect major_o");
                    if (minor_o !== expected_pixels[idx+1]) $fatal(1, "FAIL: Bresenham x_major: incorrect minor_o");
                    idx = idx + 2;
                end
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end
        if (idx/2 != expected_count/2) $fatal(1, "FAIL: Bresenham x_major: pixel count mismatch");

        // Test case 2: steep positive slope (y_major)
        apply_reset();
        start_draw(32'h00000000, 32'h00000000, 32'h00030000, 32'h000A0000);
        wait_cycles(3);

        x0 = 0; y0 = 0; x1 = 3; y1 = 10;
        dx = x1 - x0;
        dy = y1 - y0;
        xi = 1;
        if (dx < 0) begin
            xi = -1;
            dx = -dx;
        end
        D = 2*dx - dy;
        x = x0;
        expected_count = 0;

        for (y = y0; y <= y1; y = y + 1) begin
            expected_pixels[expected_count] = y;  // major
            expected_pixels[expected_count + 1] = x;  // minor
            expected_count = expected_count + 2;
            if (D > 0) begin
                x = x + xi;
                D = D + 2*(dx - dy);
            end else begin
                D = D + 2*dx;
            end
        end

        idx = 0;
        while (busy_o) begin
            if (valid_o) begin
                if (idx/2 < expected_count/2) begin
                    if (major_o !== expected_pixels[idx]) $fatal(1, "FAIL: Bresenham y_major: incorrect major_o");
                    if (minor_o !== expected_pixels[idx+1]) $fatal(1, "FAIL: Bresenham y_major: incorrect minor_o");
                    idx = idx + 2;
                end
                read_pixel();
            end else begin
                wait_cycles(1);
            end
        end
        if (idx/2 != expected_count/2) $fatal(1, "FAIL: Bresenham y_major: pixel count mismatch");

        $display("Full Bresenham algorithm test PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk_i = 0;
        rst_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;

        // Initialize
        repeat (2) @(posedge clk_i);
        #1;

        // Run all tests
        test_reset_active();
        test_reset_release();
        test_wait_state_draw_started();
        test_wait_state_x_order();
        test_wait_state_y_order();
        test_wait_state_horizontal();
        test_wait_state_vertical();
        test_wait_state_single_point();
        test_line_prep_x_major();
        test_line_prep_y_major();
        test_line_prep_equal_deltas();
        test_line_state_x_major_init();
        test_line_state_y_major_init();
        test_line_state_screen_check();
        test_raster_validity();
        test_raster_pos_slope();
        test_raster_neg_slope();
        test_raster_done();
        test_bresenham_algorithm();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
