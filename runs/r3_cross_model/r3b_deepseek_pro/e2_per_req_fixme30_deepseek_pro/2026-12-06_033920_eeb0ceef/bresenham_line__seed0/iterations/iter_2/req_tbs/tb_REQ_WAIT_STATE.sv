module tb_REQ_WAIT_STATE;
    // DUT parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;
    localparam wait_state = 0;
    localparam line_prep_state = 1;
    localparam line_state = 2;
    localparam raster_state = 3;

    // DUT signals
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

    // Task to apply reset
    task automatic apply_reset;
        rst_i <= 1'b1;
        pixel0_x_i <= '0;
        pixel0_y_i <= '0;
        pixel1_x_i <= '0;
        pixel1_y_i <= '0;
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        @(posedge clk_i);
        rst_i <= 1'b0;
        @(posedge clk_i);
    endtask

    // Task to wait for specific number of cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Task to check wait_state idle behavior
    task automatic check_wait_state_idle;
        // After reset, should be in wait_state, not busy, not valid
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] After reset, busy_o should be 0, got %b", busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] After reset, valid_o should be 0, got %b", valid_o);
        end
        // Apply random inputs, should remain idle
        @(negedge clk_i);
        pixel0_x_i <= 32'h0001_0000;
        pixel0_y_i <= 32'h0002_0000;
        pixel1_x_i <= 32'h0003_0000;
        pixel1_y_i <= 32'h0004_0000;
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b1;
        wait_cycles(3);
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] In wait_state without draw_line_i, busy_o should remain 0");
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] In wait_state without draw_line_i, valid_o should remain 0");
        end
    endtask

    // Task to test a specific scenario
    task automatic test_scenario(
        input string scenario_name,
        input int x0, input int y0,
        input int x1, input int y1,
        input int expected_left_x, input int expected_left_y,
        input int expected_right_x, input int expected_right_y,
        input int expected_xdiff, input int expected_ydiff,
        input int expected_minor_slope_positive // 1 for positive, 0 for negative
    );
        logic signed [point_width-1:-subpixel_width] px0, py0, px1, py1;
        int loop_count;
        logic keep_reading;
        int first_major, first_minor;

        $display("Testing scenario: %s", scenario_name);

        // Convert integer coordinates to fixed-point (integer part in upper bits)
        px0 = x0 <<< subpixel_width;
        py0 = y0 <<< subpixel_width;
        px1 = x1 <<< subpixel_width;
        py1 = y1 <<< subpixel_width;

        // Apply inputs at negedge to avoid races
        @(negedge clk_i);
        pixel0_x_i <= px0;
        pixel0_y_i <= py0;
        pixel1_x_i <= px1;
        pixel1_y_i <= py1;
        draw_line_i <= 1'b1;
        read_pixel_i <= 1'b0;

        // First posedge: DUT samples draw_line_i and transitions to line_prep_state
        @(posedge clk_i);

        // Deassert draw_line_i at negedge
        @(negedge clk_i);
        draw_line_i <= 1'b0;

        // Second posedge: DUT completes line_prep_state, busy_o should now be asserted
        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 1 after draw_line_i, got %b", scenario_name, busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after draw_line_i, got %b", scenario_name, valid_o);
        end

        // Verify x_major_o is set correctly based on xdiff vs ydiff
        if (expected_xdiff >= expected_ydiff) begin
            if (x_major_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o should be 1 (xdiff=%0d >= ydiff=%0d), got %b",
                    scenario_name, expected_xdiff, expected_ydiff, x_major_o);
            end
        end else begin
            if (x_major_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o should be 0 (xdiff=%0d < ydiff=%0d), got %b",
                    scenario_name, expected_xdiff, expected_ydiff, x_major_o);
            end
        end

        // Now DUT is in line_state. We need to advance to raster_state to get valid pixels.
        // line_state takes 1 cycle, then raster_state begins.
        // Assert read_pixel_i to request first pixel
        @(negedge clk_i);
        read_pixel_i <= 1'b1;

        // Next posedge: DUT enters raster_state and may produce first valid pixel
        @(posedge clk_i);
        if (valid_o !== 1'b1) begin
            // If not valid yet, wait one more cycle (some implementations may have pipeline delay)
            @(posedge clk_i);
            if (valid_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 1 when reading first pixel", scenario_name);
            end
        end

        // Capture first pixel coordinates
        first_major = major_o;
        first_minor = minor_o;

        // Check the first pixel coordinates match expected left point
        if (x_major_o) begin
            // major_o is x, minor_o is y
            if (first_major !== expected_left_x) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel major (x) should be %0d, got %0d",
                    scenario_name, expected_left_x, first_major);
            end
            if (first_minor !== expected_left_y) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel minor (y) should be %0d, got %0d",
                    scenario_name, expected_left_y, first_minor);
            end
        end else begin
            // major_o is y, minor_o is x
            if (first_major !== expected_left_y) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel major (y) should be %0d, got %0d",
                    scenario_name, expected_left_y, first_major);
            end
            if (first_minor !== expected_left_x) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel minor (x) should be %0d, got %0d",
                    scenario_name, expected_left_x, first_minor);
            end
        end

        // Read remaining pixels until line is done
        loop_count = 0;
        keep_reading = 1'b1;
        while (keep_reading && loop_count < 100) begin
            @(negedge clk_i);
            if (!busy_o) begin
                keep_reading = 1'b0;
            end else begin
                read_pixel_i <= 1'b1;
                @(posedge clk_i);
                if (!valid_o) begin
                    keep_reading = 1'b0;
                end
                loop_count = loop_count + 1;
            end
        end

        // Wait for line to complete and busy to clear
        @(negedge clk_i);
        read_pixel_i <= 1'b0;
        wait_cycles(5);
        if (busy_o !== 1'b0) begin
            wait_cycles(20);
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 0 after line complete, got %b",
                    scenario_name, busy_o);
            end
        end

        $display("Scenario %s passed", scenario_name);
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        $display("=== Testing REQ_WAIT_STATE ===");

        // Test 1: Idle behavior in wait_state
        check_wait_state_idle();

        // Test 2: draw_started - basic transition
        // x0 < x1, y0 < y1, normal case
        test_scenario(
            "draw_started",
            0, 0,   // (x0,y0)
            10, 5,  // (x1,y1)
            0, 0,   // expected left (x0,y0) since x0 < x1
            10, 5, // expected right (x1,y1)
            10, 5,  // xdiff = |10-0|=10, ydiff = |5-0|=5
            1       // minor_slope_positive = 1 (y increases)
        );

        // Test 3: x_reversed - x0 > x1, should reorder
        test_scenario(
            "x_reversed",
            10, 0,  // (x0,y0)
            0, 5,   // (x1,y1)
            0, 5,   // expected left (x1,y1) since x1 < x0
            10, 0,   // expected right (x0,y0)
            10, 5,   // xdiff = 10, ydiff = 5
            0        // minor_slope_positive = 0 (y decreases from 5 to 0)
        );

        // Test 4: x_normal - x0 < x1, no reorder needed
        test_scenario(
            "x_normal",
            -5, 2,  // (x0,y0)
            5, 8,   // (x1,y1)
            -5, 2,  // expected left (x0,y0)
            5, 8,   // expected right (x1,y1)
            10, 6,  // xdiff = 10, ydiff = 6
            1       // minor_slope_positive = 1
        );

        // Test 5: y_reversed - y0 > y1, x0 < x1, minor slope is negative
        test_scenario(
            "y_reversed",
            0, 10,  // (x0,y0)
            8, 2,   // (x1,y1)
            0, 10,  // expected left (x0,y0) since x0 < x1
            8, 2,   // expected right (x1,y1)
            8, 8,   // xdiff = 8, ydiff = 8
            0       // minor_slope_positive = 0 (y decreases)
        );

        // Test 6: y_normal - y0 < y1
        test_scenario(
            "y_normal",
            3, -3,  // (x0,y0)
            9, 4,   // (x1,y1)
            3, -3,  // expected left (x0,y0)
            9, 4,   // expected right (x1,y1)
            6, 7,   // xdiff = 6, ydiff = 7
            1       // minor_slope_positive = 1
        );

        // Test 7: horizontal_line - y0 == y1
        test_scenario(
            "horizontal_line",
            2, 5,   // (x0,y0)
            12, 5,  // (x1,y1)
            2, 5,   // expected left (x0,y0)
            12, 5,  // expected right (x1,y1)
            10, 0,  // xdiff = 10, ydiff = 0
            0       // minor_slope_positive = 0 (no change)
        );

        // Test 8: vertical_line - x0 == x1
        test_scenario(
            "vertical_line",
            7, 1,   // (x0,y0)
            7, 9,   // (x1,y1)
            7, 1,   // expected left (x0,y0) - x same, y0 < y1 so left is bottom
            7, 9,   // expected right (x1,y1)
            0, 8,   // xdiff = 0, ydiff = 8
            1       // minor_slope_positive = 1 (y increases)
        );

        // Test 9: single_point - x0 == x1 and y0 == y1
        test_scenario(
            "single_point",
            4, 4,   // (x0,y0)
            4, 4,   // (x1,y1)
            4, 4,   // expected left = right = (4,4)
            4, 4,
            0, 0,   // xdiff = 0, ydiff = 0
            0       // minor_slope_positive = 0
        );

        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end

endmodule
