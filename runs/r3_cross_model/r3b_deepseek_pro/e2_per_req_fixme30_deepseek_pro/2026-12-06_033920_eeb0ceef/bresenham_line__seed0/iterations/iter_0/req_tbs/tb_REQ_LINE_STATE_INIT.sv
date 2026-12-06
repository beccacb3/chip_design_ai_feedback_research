module tb_REQ_LINE_STATE_INIT;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam TOTAL_WIDTH = POINT_WIDTH + SUBPIXEL_WIDTH;

    // DUT states
    localparam WAIT_STATE = 0;
    localparam LINE_PREP_STATE = 1;
    localparam LINE_STATE = 2;
    localparam RASTER_STATE = 3;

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

    // Helper function: extract integer part from fixed-point
    function automatic signed [POINT_WIDTH-1:0] get_int_part(input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] val);
        get_int_part = val[POINT_WIDTH-1:0];
    endfunction

    // Helper function: check if a point is inside screen (0 to 2^POINT_WIDTH-1)
    function automatic is_inside_screen(input signed [POINT_WIDTH-1:0] x, input signed [POINT_WIDTH-1:0] y);
        is_inside_screen = (x >= 0) && (x < (1 << POINT_WIDTH)) && (y >= 0) && (y < (1 << POINT_WIDTH));
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1;
        pixel0_x_i <= 0;
        pixel0_y_i <= 0;
        pixel1_x_i <= 0;
        pixel1_y_i <= 0;
        draw_line_i <= 0;
        read_pixel_i <= 0;
        @(posedge clk);
        rst <= 0;
        @(posedge clk);
    endtask

    // Task: drive a line drawing request and wait until line_state
    // Returns 1 if we reached line_state, 0 on timeout
    task automatic drive_to_line_state(
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1,
        output logic success
    );
        integer timeout;
        success = 0;
        timeout = 100;

        // Set up inputs
        pixel0_x_i <= x0;
        pixel0_y_i <= y0;
        pixel1_x_i <= x1;
        pixel1_y_i <= y1;
        draw_line_i <= 1;
        read_pixel_i <= 0;

        @(posedge clk);
        draw_line_i <= 0;

        // Wait for busy_o to go high (line_prep_state), then wait for line_state
        // We detect line_state by observing the transition: after line_prep_state,
        // the DUT enters line_state for one cycle, then raster_state.
        // We need to capture the outputs during line_state.
        // The DUT sets outputs in line_state combinatorially or on the next edge.
        // According to spec: in line_state, outputs are initialized.
        // We'll wait a few cycles and sample when state transitions to raster_state.
        while (timeout > 0) begin
            @(posedge clk);
            timeout--;
            // When busy_o goes high, we are in line_prep_state or later
            if (busy_o) begin
                // Next cycle should be line_state, then raster_state
                // We'll sample at the posedge after line_state
                // Actually, let's wait for valid_o to potentially assert
                // But we need to check line_state outputs specifically.
                // The DUT transitions: wait -> line_prep -> line -> raster
                // In line_state, it sets major_o, minor_o, major_goal, eps, busy_o, valid_o
                // Then transitions to raster_state.
                // We'll wait 2 more cycles to ensure we passed line_state
                repeat(2) @(posedge clk);
                success = 1;
                break;
            end
        end
    endtask

    // Task: verify line_state initialization for a given scenario
    task automatic check_line_state_init(
        input string scenario_name,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1,
        input logic expected_x_major,
        input signed [POINT_WIDTH-1:0] expected_major,
        input signed [POINT_WIDTH-1:0] expected_minor,
        input signed [POINT_WIDTH-1:0] expected_major_goal,
        input logic expected_valid
    );
        logic success;
        logic signed [POINT_WIDTH-1:0] actual_major;
        logic signed [POINT_WIDTH-1:0] actual_minor;
        logic actual_x_major;
        logic actual_valid;
        logic actual_busy;

        // Drive to line_state
        drive_to_line_state(x0, y0, x1, y1, success);
        if (!success) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: Timeout waiting for line_state", scenario_name);
        end

        // Sample outputs after line_state has executed
        // The DUT sets these in line_state, and they should be stable when we sample
        actual_major = major_o;
        actual_minor = minor_o;
        actual_x_major = x_major_o;
        actual_valid = valid_o;
        actual_busy = busy_o;

        // Check x_major_o
        if (actual_x_major !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %b, got %b",
                   scenario_name, expected_x_major, actual_x_major);
        end

        // Check major_o
        if (actual_major !== expected_major) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %d, got %d",
                   scenario_name, expected_major, actual_major);
        end

        // Check minor_o
        if (actual_minor !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %d, got %d",
                   scenario_name, expected_minor, actual_minor);
        end

        // Check valid_o
        if (actual_valid !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %b, got %b",
                   scenario_name, expected_valid, actual_valid);
        end

        // Check busy_o is high
        if (actual_busy !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high, got %b",
                   scenario_name, actual_busy);
        end

        // Check that DUT transitions to raster_state (by checking it's not stuck)
        // We can verify by reading a pixel and seeing valid_o toggle
        // But for this test, we just confirm the initialization values.

        $display("PASS: [REQ_LINE_STATE_INIT] %s check passed", scenario_name);
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 0;

        apply_reset();

        // ============================================
        // Scenario 1: x_major_init, left_inside
        // ============================================
        // x_major: |xdiff| >= |ydiff|
        // left_inside: left_pixel is inside screen
        // Use points: (10.0, 20.0) to (30.0, 25.0)
        // xdiff = 20, ydiff = 5 -> x_major
        // left_pixel = (10, 20) -> inside screen
        // expected: major_o = 10, minor_o = 20, major_goal = 30
        // valid_o = 1 (inside)
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            // Fixed-point: integer part in upper bits, fractional in lower
            // For simplicity, use zero fractional part
            x0 = 10 << SUBPIXEL_WIDTH;
            y0 = 20 << SUBPIXEL_WIDTH;
            x1 = 30 << SUBPIXEL_WIDTH;
            y1 = 25 << SUBPIXEL_WIDTH;

            exp_major = 10;
            exp_minor = 20;
            exp_goal = 30;
            exp_valid = 1;

            check_line_state_init("x_major_init_left_inside", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 2: x_major_init, left_outside
        // ============================================
        // x_major, but left_pixel is outside screen (negative x)
        // Use points: (-5.0, 10.0) to (20.0, 15.0)
        // xdiff = 25, ydiff = 5 -> x_major
        // left_pixel = (-5, 10) -> outside screen (x negative)
        // expected: major_o = -5, minor_o = 10, major_goal = 20
        // valid_o = 0 (outside)
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = -5 << SUBPIXEL_WIDTH;
            y0 = 10 << SUBPIXEL_WIDTH;
            x1 = 20 << SUBPIXEL_WIDTH;
            y1 = 15 << SUBPIXEL_WIDTH;

            exp_major = -5;
            exp_minor = 10;
            exp_goal = 20;
            exp_valid = 0;

            check_line_state_init("x_major_init_left_outside", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 3: y_major_init, left_inside
        // ============================================
        // y_major: |ydiff| > |xdiff|
        // left_inside: left_pixel is inside screen
        // Use points: (5.0, 10.0) to (10.0, 40.0)
        // xdiff = 5, ydiff = 30 -> y_major
        // left_pixel = (5, 10) -> inside screen
        // expected: major_o = 10 (left_pixel_y), minor_o = 5 (left_pixel_x), major_goal = 40 (right_pixel_y)
        // valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 5 << SUBPIXEL_WIDTH;
            y0 = 10 << SUBPIXEL_WIDTH;
            x1 = 10 << SUBPIXEL_WIDTH;
            y1 = 40 << SUBPIXEL_WIDTH;

            exp_major = 10;  // left_pixel_y
            exp_minor = 5;   // left_pixel_x
            exp_goal = 40;   // right_pixel_y
            exp_valid = 1;

            check_line_state_init("y_major_init_left_inside", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 4: y_major_init, left_outside
        // ============================================
        // y_major, left_pixel outside screen (y too large)
        // Use points: (5.0, 70000.0) to (10.0, 70010.0)
        // xdiff = 5, ydiff = 10 -> y_major
        // left_pixel = (5, 70000) -> outside screen (y > 65535)
        // expected: major_o = 70000, minor_o = 5, major_goal = 70010
        // valid_o = 0
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 5 << SUBPIXEL_WIDTH;
            y0 = 70000 << SUBPIXEL_WIDTH;
            x1 = 10 << SUBPIXEL_WIDTH;
            y1 = 70010 << SUBPIXEL_WIDTH;

            exp_major = 70000;
            exp_minor = 5;
            exp_goal = 70010;
            exp_valid = 0;

            check_line_state_init("y_major_init_left_outside", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 5: x_major_init, left on boundary (inside)
        // ============================================
        // x_major, left_pixel at (0, 0) -> inside screen
        // Use points: (0.0, 0.0) to (100.0, 50.0)
        // xdiff = 100, ydiff = 50 -> x_major
        // left_pixel = (0, 0) -> inside
        // expected: major_o = 0, minor_o = 0, major_goal = 100, valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 0;
            y0 = 0;
            x1 = 100 << SUBPIXEL_WIDTH;
            y1 = 50 << SUBPIXEL_WIDTH;

            exp_major = 0;
            exp_minor = 0;
            exp_goal = 100;
            exp_valid = 1;

            check_line_state_init("x_major_init_left_boundary_inside", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 6: y_major_init, left on max boundary (outside)
        // ============================================
        // y_major, left_pixel at (0, 65536) -> outside screen (y = 65536 >= 65536)
        // Use points: (0.0, 65536.0) to (10.0, 65540.0)
        // xdiff = 10, ydiff = 4 -> x_major actually, need y_major
        // Let's use: (0.0, 65536.0) to (5.0, 65550.0)
        // xdiff = 5, ydiff = 14 -> y_major
        // left_pixel = (0, 65536) -> outside (y >= 65536)
        // expected: major_o = 65536, minor_o = 0, major_goal = 65550, valid_o = 0
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 0;
            y0 = 65536 << SUBPIXEL_WIDTH;
            x1 = 5 << SUBPIXEL_WIDTH;
            y1 = 65550 << SUBPIXEL_WIDTH;

            exp_major = 65536;
            exp_minor = 0;
            exp_goal = 65550;
            exp_valid = 0;

            check_line_state_init("y_major_init_left_outside_max", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 7: x_major_init with negative coordinates (outside)
        // ============================================
        // x_major, left_pixel negative in both axes
        // Use points: (-10.0, -20.0) to (30.0, 10.0)
        // xdiff = 40, ydiff = 30 -> x_major
        // left_pixel = (-10, -20) -> outside
        // expected: major_o = -10, minor_o = -20, major_goal = 30, valid_o = 0
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = -10 << SUBPIXEL_WIDTH;
            y0 = -20 << SUBPIXEL_WIDTH;
            x1 = 30 << SUBPIXEL_WIDTH;
            y1 = 10 << SUBPIXEL_WIDTH;

            exp_major = -10;
            exp_minor = -20;
            exp_goal = 30;
            exp_valid = 0;

            check_line_state_init("x_major_init_negative_outside", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 8: y_major_init with swapped endpoints (right to left)
        // ============================================
        // The DUT should reorder endpoints so left_pixel is the one with smaller major coordinate.
        // For y_major, left_pixel_y < right_pixel_y.
        // Use points: (10.0, 50.0) to (5.0, 10.0) -> DUT should swap to (5,10) to (10,50)
        // xdiff = 5, ydiff = 40 -> y_major
        // left_pixel after swap = (5, 10) -> inside
        // expected: major_o = 10, minor_o = 5, major_goal = 50, valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 10 << SUBPIXEL_WIDTH;
            y0 = 50 << SUBPIXEL_WIDTH;
            x1 = 5 << SUBPIXEL_WIDTH;
            y1 = 10 << SUBPIXEL_WIDTH;

            exp_major = 10;  // left_pixel_y after swap
            exp_minor = 5;   // left_pixel_x after swap
            exp_goal = 50;   // right_pixel_y after swap
            exp_valid = 1;

            check_line_state_init("y_major_init_swapped_endpoints", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 9: x_major_init with swapped endpoints
        // ============================================
        // x_major, right to left: (30, 20) to (10, 25)
        // DUT should swap to (10, 25) to (30, 20)
        // xdiff = 20, ydiff = 5 -> x_major
        // left_pixel after swap = (10, 25) -> inside
        // expected: major_o = 10, minor_o = 25, major_goal = 30, valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 30 << SUBPIXEL_WIDTH;
            y0 = 20 << SUBPIXEL_WIDTH;
            x1 = 10 << SUBPIXEL_WIDTH;
            y1 = 25 << SUBPIXEL_WIDTH;

            exp_major = 10;
            exp_minor = 25;
            exp_goal = 30;
            exp_valid = 1;

            check_line_state_init("x_major_init_swapped_endpoints", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 10: x_major_init with fractional parts (should use integer part)
        // ============================================
        // x_major, points with fractional parts
        // Use: (10.5, 20.25) to (30.75, 25.125)
        // xdiff = 20.25, ydiff = 4.875 -> x_major
        // left_pixel integer parts: (10, 20) -> inside
        // expected: major_o = 10, minor_o = 20, major_goal = 30 (integer part of right_pixel_x)
        // valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            // 10.5 in fixed-point: 10 << 16 + 0.5 * 65536 = 10*65536 + 32768
            x0 = (10 << SUBPIXEL_WIDTH) + 32768;
            y0 = (20 << SUBPIXEL_WIDTH) + 16384;  // 20.25
            x1 = (30 << SUBPIXEL_WIDTH) + 49152;  // 30.75
            y1 = (25 << SUBPIXEL_WIDTH) + 8192;   // 25.125

            exp_major = 10;
            exp_minor = 20;
            exp_goal = 30;
            exp_valid = 1;

            check_line_state_init("x_major_init_fractional", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 11: y_major_init with fractional parts
        // ============================================
        // y_major, points with fractional parts
        // Use: (5.5, 10.75) to (10.25, 40.5)
        // xdiff = 4.75, ydiff = 29.75 -> y_major
        // left_pixel integer parts: (5, 10) -> inside
        // expected: major_o = 10, minor_o = 5, major_goal = 40
        // valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = (5 << SUBPIXEL_WIDTH) + 32768;   // 5.5
            y0 = (10 << SUBPIXEL_WIDTH) + 49152;  // 10.75
            x1 = (10 << SUBPIXEL_WIDTH) + 16384;  // 10.25
            y1 = (40 << SUBPIXEL_WIDTH) + 32768;  // 40.5

            exp_major = 10;
            exp_minor = 5;
            exp_goal = 40;
            exp_valid = 1;

            check_line_state_init("y_major_init_fractional", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 12: Equal xdiff and ydiff (x_major by default? spec says x_major if |xdiff| >= |ydiff|)
        // ============================================
        // xdiff == ydiff -> x_major
        // Use: (0, 0) to (20, 20)
        // xdiff = 20, ydiff = 20 -> x_major
        // left_pixel = (0, 0) -> inside
        // expected: major_o = 0, minor_o = 0, major_goal = 20, valid_o = 1
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 0;
            y0 = 0;
            x1 = 20 << SUBPIXEL_WIDTH;
            y1 = 20 << SUBPIXEL_WIDTH;

            exp_major = 0;
            exp_minor = 0;
            exp_goal = 20;
            exp_valid = 1;

            check_line_state_init("equal_diff_x_major", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end

endmodule
