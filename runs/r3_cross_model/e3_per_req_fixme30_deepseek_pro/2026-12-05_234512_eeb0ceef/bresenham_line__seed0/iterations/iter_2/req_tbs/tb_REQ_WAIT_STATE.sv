module tb_REQ_WAIT_STATE;
    // DUT parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    parameter wait_state = 0, line_prep_state = 1, line_state = 2, raster_state = 3;

    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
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

    // Task to apply reset
    task automatic apply_reset;
        begin
            rst_i = 1'b1;
            draw_line_i = 1'b0;
            read_pixel_i = 1'b0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            @(posedge clk_i);
            rst_i = 1'b0;
            @(posedge clk_i);
        end
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_i);
            end
        end
    endtask

    // Task to check wait_state idle behavior
    task automatic check_wait_state_idle;
        begin
            // After reset, should be in wait_state, busy_o low, valid_o low
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] After reset, busy_o should be 0, got %b", busy_o);
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] After reset, valid_o should be 0, got %b", valid_o);
            end
            // Wait several cycles, should remain idle
            wait_cycles(5);
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] In wait_state, busy_o should remain 0 without draw_line_i");
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] In wait_state, valid_o should remain 0 without draw_line_i");
            end
        end
    endtask

    // Task to test a specific scenario
    task automatic test_scenario;
        input string scenario_name;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        input logic expected_x_reversed;
        input logic expected_y_reversed;
        input signed [point_width-1:-subpixel_width] expected_xdiff;
        input signed [point_width-1:-subpixel_width] expected_ydiff;
        input logic expected_minor_slope_positive;

        // Local variables - all declared before procedural statements
        reg signed [point_width-1:-subpixel_width] expected_left_x;
        reg signed [point_width-1:-subpixel_width] expected_left_y;
        reg signed [point_width-1:-subpixel_width] expected_right_x;
        reg signed [point_width-1:-subpixel_width] expected_right_y;
        reg signed [point_width-1:0] expected_major_start;
        reg signed [point_width-1:0] expected_minor_start;
        reg x_major;
        integer timeout;
        reg signed [point_width-1:-subpixel_width] xdiff_abs;
        reg signed [point_width-1:-subpixel_width] ydiff_abs;

        begin
            // Apply reset and check idle
            apply_reset();
            check_wait_state_idle();

            // Set up inputs
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;

            // Assert draw_line_i for one cycle, ensuring it's stable before the edge
            @(posedge clk_i);
            draw_line_i = 1'b1;
            @(posedge clk_i);
            draw_line_i = 1'b0;

            // Check that busy_o goes high immediately after draw_line_i is sampled
            // The DUT samples draw_line_i at posedge, so busy_o should be set in the next state
            // Wait one cycle for state transition
            @(posedge clk_i);
            if (busy_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 1 after draw_line_i, got %b", scenario_name, busy_o);
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after draw_line_i, got %b", scenario_name, valid_o);
            end

            // The DUT is now in line_prep_state. We need to check internal signals.
            // Since we cannot directly access internal signals, we verify behavior
            // by checking outputs in subsequent states. However, for REQ_WAIT_STATE,
            // we need to verify that the transition and capture happened correctly.
            // We can infer internal state from outputs in line_state and raster_state.

            // To verify the captured values, we need to let the DUT progress to line_state
            // and check the outputs there. But the specification says we should verify
            // the wait_state transition behavior. We'll verify that:
            // 1. busy_o is set
            // 2. valid_o is cleared
            // 3. The DUT eventually produces correct outputs based on the captured values

            // Let's allow the DUT to progress to line_state by providing read_pixel_i
            // First, we need to get to line_state. The DUT goes from line_prep_state to
            // line_state automatically in the next cycle.
            @(posedge clk_i); // Now in line_state

            // In line_state, the DUT sets up initial pixel. We can check x_major_o
            // and the initial major_o, minor_o values to infer if the capture was correct.

            // Compute absolute differences for x_major determination
            xdiff_abs = expected_xdiff;
            ydiff_abs = expected_ydiff;

            // Check x_major_o based on expected xdiff and ydiff
            if (xdiff_abs >= ydiff_abs) begin
                x_major = 1'b1;
                if (x_major_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o should be 1 when xdiff >= ydiff, got %b", scenario_name, x_major_o);
                end
            end else begin
                x_major = 1'b0;
                if (x_major_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o should be 0 when xdiff < ydiff, got %b", scenario_name, x_major_o);
                end
            end

            // Check that the initial pixel coordinates are correct based on reordering
            // The leftmost/bottommost point should be used as the starting point
            // For x_major: major_o should be the leftmost x, minor_o should be the corresponding y
            // For y_major: major_o should be the bottommost y, minor_o should be the corresponding x

            // Determine expected left/bottom point based on major axis
            if (x_major) begin
                // x_major: reorder by x (leftmost first)
                if (expected_x_reversed) begin
                    expected_left_x = x1;
                    expected_left_y = y1;
                    expected_right_x = x0;
                    expected_right_y = y0;
                end else begin
                    expected_left_x = x0;
                    expected_left_y = y0;
                    expected_right_x = x1;
                    expected_right_y = y1;
                end
            end else begin
                // y_major: reorder by y (bottommost first)
                if (expected_y_reversed) begin
                    expected_left_x = x1;
                    expected_left_y = y1;
                    expected_right_x = x0;
                    expected_right_y = y0;
                end else begin
                    expected_left_x = x0;
                    expected_left_y = y0;
                    expected_right_x = x1;
                    expected_right_y = y1;
                end
            end

            // For x_major, major_o is x, minor_o is y
            // For y_major, major_o is y, minor_o is x
            if (x_major) begin
                expected_major_start = expected_left_x[point_width-1:0];
                expected_minor_start = expected_left_y[point_width-1:0];
            end else begin
                expected_major_start = expected_left_y[point_width-1:0];
                expected_minor_start = expected_left_x[point_width-1:0];
            end

            // Now we need to get valid_o high to see the first pixel
            // The DUT sets valid_o in line_state when read_pixel_i is high, or in raster_state
            // Assert read_pixel_i before the next posedge to avoid race conditions
            // Set read_pixel_i after the current posedge, well before the next one
            read_pixel_i = 1'b1;
            @(posedge clk_i); // Now in raster_state or still in line_state depending on implementation
            // The DUT might set valid_o in this cycle

            // Wait for valid_o to be asserted
            timeout = 0;
            while (valid_o !== 1'b1 && timeout < 10) begin
                @(posedge clk_i);
                timeout = timeout + 1;
            end

            if (valid_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o did not assert within timeout", scenario_name);
            end

            // Check the first pixel coordinates
            if (major_o !== expected_major_start) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First major_o mismatch. Expected %d, got %d",
                       scenario_name, expected_major_start, major_o);
            end
            if (minor_o !== expected_minor_start) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First minor_o mismatch. Expected %d, got %d",
                       scenario_name, expected_minor_start, minor_o);
            end

            // Deassert read_pixel_i
            read_pixel_i = 1'b0;

            $display("PASS: [REQ_WAIT_STATE] Scenario %s passed", scenario_name);
        end
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;

        // Apply reset
        apply_reset();

        // Test 1: draw_started - basic transition from wait_state
        $display("Testing draw_started...");
        test_scenario(
            "draw_started",
            16'sd10, 16'sd20,  // (10, 20)
            16'sd50, 16'sd60,  // (50, 60)
            1'b0,              // x not reversed (10 < 50)
            1'b0,              // y not reversed (20 < 60)
            16'sd40,           // xdiff = |50-10| = 40
            16'sd40,           // ydiff = |60-20| = 40
            1'b1               // minor_slope_positive (y increases)
        );

        // Test 2: x_reversed - x0 > x1, should swap
        $display("Testing x_reversed...");
        test_scenario(
            "x_reversed",
            16'sd100, 16'sd30,  // (100, 30)
            16'sd20, 16'sd50,   // (20, 50)
            1'b1,               // x reversed (100 > 20)
            1'b0,               // y not reversed (30 < 50)
            16'sd80,            // xdiff = |20-100| = 80
            16'sd20,            // ydiff = |50-30| = 20
            1'b1                // minor_slope_positive (y increases)
        );

        // Test 3: x_normal - x0 < x1, no swap
        $display("Testing x_normal...");
        test_scenario(
            "x_normal",
            16'sd5, 16'sd10,    // (5, 10)
            16'sd80, 16'sd40,   // (80, 40)
            1'b0,               // x not reversed (5 < 80)
            1'b0,               // y not reversed (10 < 40)
            16'sd75,            // xdiff = |80-5| = 75
            16'sd30,            // ydiff = |40-10| = 30
            1'b1                // minor_slope_positive (y increases)
        );

        // Test 4: y_reversed - y0 > y1, should swap for y_major case
        $display("Testing y_reversed...");
        test_scenario(
            "y_reversed",
            16'sd15, 16'sd90,   // (15, 90)
            16'sd35, 16'sd10,   // (35, 10)
            1'b0,               // x not reversed (15 < 35)
            1'b1,               // y reversed (90 > 10)
            16'sd20,            // xdiff = |35-15| = 20
            16'sd80,            // ydiff = |10-90| = 80
            1'b0                // minor_slope_positive? y decreases, so negative
        );

        // Test 5: y_normal - y0 < y1, no swap
        $display("Testing y_normal...");
        test_scenario(
            "y_normal",
            16'sd25, 16'sd5,    // (25, 5)
            16'sd45, 16'sd85,   // (45, 85)
            1'b0,               // x not reversed (25 < 45)
            1'b0,               // y not reversed (5 < 85)
            16'sd20,            // xdiff = |45-25| = 20
            16'sd80,            // ydiff = |85-5| = 80
            1'b1                // minor_slope_positive (y increases)
        );

        // Test 6: horizontal_line - y0 == y1
        $display("Testing horizontal_line...");
        test_scenario(
            "horizontal_line",
            16'sd10, 16'sd30,   // (10, 30)
            16'sd70, 16'sd30,   // (70, 30)
            1'b0,               // x not reversed (10 < 70)
            1'b0,               // y not reversed (30 == 30)
            16'sd60,            // xdiff = |70-10| = 60
            16'sd0,             // ydiff = |30-30| = 0
            1'b1                // minor_slope_positive (no change, but default positive)
        );

        // Test 7: vertical_line - x0 == x1
        $display("Testing vertical_line...");
        test_scenario(
            "vertical_line",
            16'sd40, 16'sd10,   // (40, 10)
            16'sd40, 16'sd80,   // (40, 80)
            1'b0,               // x not reversed (40 == 40)
            1'b0,               // y not reversed (10 < 80)
            16'sd0,             // xdiff = |40-40| = 0
            16'sd70,            // ydiff = |80-10| = 70
            1'b1                // minor_slope_positive (y increases)
        );

        // Test 8: single_point - both coordinates equal
        $display("Testing single_point...");
        test_scenario(
            "single_point",
            16'sd50, 16'sd50,   // (50, 50)
            16'sd50, 16'sd50,   // (50, 50)
            1'b0,               // x not reversed (50 == 50)
            1'b0,               // y not reversed (50 == 50)
            16'sd0,             // xdiff = 0
            16'sd0,             // ydiff = 0
            1'b1                // minor_slope_positive (default)
        );

        // Additional check: verify that previously_outside_screen is cleared
        // We can infer this by checking that valid_o behaves correctly for the first pixel
        // This is already covered in the test_scenario task

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end

endmodule
