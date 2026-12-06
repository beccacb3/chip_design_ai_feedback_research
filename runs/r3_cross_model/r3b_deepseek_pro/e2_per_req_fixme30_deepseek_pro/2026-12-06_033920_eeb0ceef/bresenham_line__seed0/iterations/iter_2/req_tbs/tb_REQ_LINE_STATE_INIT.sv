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
    task automatic apply_reset;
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

    // Task: drive a line drawing request and wait until line_state outputs are valid
    // The DUT sequence: wait_state -> line_prep_state (1 cycle) -> line_state (1 cycle) -> raster_state
    // We sample outputs on the posedge after line_state, which is the entry to raster_state.
    // At that edge, the outputs set in line_state are visible.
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

        // Wait for busy_o to go high, indicating we've left wait_state
        // Then wait exactly 2 more cycles: one for line_prep_state, one for line_state
        // Sample on the 3rd posedge after busy_o asserts (which is entry to raster_state)
        for (timeout = 100; timeout > 0; timeout = timeout - 1) begin
            @(posedge clk);
            if (busy_o) begin
                // busy_o asserted during line_prep_state or line_state
                // Wait 2 more cycles to pass through line_state and land in raster_state
                @(posedge clk);
                @(posedge clk);
                success = 1;
                timeout = 0; // exit loop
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
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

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
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = 5 << SUBPIXEL_WIDTH;
            y0 = 10 << SUBPIXEL_WIDTH;
            x1 = 10 << SUBPIXEL_WIDTH;
            y1 = 40 << SUBPIXEL_WIDTH;

            exp_major = 10;
            exp_minor = 5;
            exp_goal = 40;
            exp_valid = 1;

            check_line_state_init("y_major_init_left_inside", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 4: y_major_init, left_outside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            // Both endpoints have y outside the screen (y > 65535)
            // For y-major, the "left pixel" is the one with smaller y (bottom-most)
            // Both are outside, so valid_o should be 0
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
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            // y0 = 65536, which is exactly 2^POINT_WIDTH, so it's outside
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
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            // y0 > y1, so DUT should swap to draw bottom-to-top
            // left_pixel will be (x1, y1) = (5, 10)
            x0 = 10 << SUBPIXEL_WIDTH;
            y0 = 50 << SUBPIXEL_WIDTH;
            x1 = 5 << SUBPIXEL_WIDTH;
            y1 = 10 << SUBPIXEL_WIDTH;

            // For y-major: major_o = int(left_pixel_y) = 10
            //              minor_o = int(left_pixel_x) = 5
            //              major_goal = int(right_pixel_y) = 50
            exp_major = 10;
            exp_minor = 5;
            exp_goal = 50;
            exp_valid = 1;

            check_line_state_init("y_major_init_swapped_endpoints", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 9: x_major_init with swapped endpoints
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            // x0 > x1, so DUT should swap to draw left-to-right
            // left_pixel will be (x1, y1) = (10, 25)
            x0 = 30 << SUBPIXEL_WIDTH;
            y0 = 20 << SUBPIXEL_WIDTH;
            x1 = 10 << SUBPIXEL_WIDTH;
            y1 = 25 << SUBPIXEL_WIDTH;

            // For x-major: major_o = int(left_pixel_x) = 10
            //              minor_o = int(left_pixel_y) = 25
            //              major_goal = int(right_pixel_x) = 30
            exp_major = 10;
            exp_minor = 25;
            exp_goal = 30;
            exp_valid = 1;

            check_line_state_init("x_major_init_swapped_endpoints", x0, y0, x1, y1,
                                  1'b1, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 10: x_major_init with fractional parts
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = (10 << SUBPIXEL_WIDTH) + 32768;
            y0 = (20 << SUBPIXEL_WIDTH) + 16384;
            x1 = (30 << SUBPIXEL_WIDTH) + 49152;
            y1 = (25 << SUBPIXEL_WIDTH) + 8192;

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
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic signed [POINT_WIDTH-1:0] exp_major, exp_minor, exp_goal;
            logic exp_valid;

            x0 = (5 << SUBPIXEL_WIDTH) + 32768;
            y0 = (10 << SUBPIXEL_WIDTH) + 49152;
            x1 = (10 << SUBPIXEL_WIDTH) + 16384;
            y1 = (40 << SUBPIXEL_WIDTH) + 32768;

            exp_major = 10;
            exp_minor = 5;
            exp_goal = 40;
            exp_valid = 1;

            check_line_state_init("y_major_init_fractional", x0, y0, x1, y1,
                                  1'b0, exp_major, exp_minor, exp_goal, exp_valid);
        end

        apply_reset();

        // ============================================
        // Scenario 12: Equal xdiff and ydiff (x_major)
        // ============================================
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

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end

endmodule
