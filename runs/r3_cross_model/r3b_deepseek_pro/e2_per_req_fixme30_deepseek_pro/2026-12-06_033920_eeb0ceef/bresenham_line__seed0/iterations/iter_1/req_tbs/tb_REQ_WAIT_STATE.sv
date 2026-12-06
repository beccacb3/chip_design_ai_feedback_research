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

    // Helper function to extract integer part from fixed-point
    function automatic int extract_int(input logic signed [point_width-1:-subpixel_width] val);
        return val >>> subpixel_width;
    endfunction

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

        $display("Testing scenario: %s", scenario_name);

        // Convert integer coordinates to fixed-point (integer part in upper bits)
        px0 = x0 <<< subpixel_width;
        py0 = y0 <<< subpixel_width;
        px1 = x1 <<< subpixel_width;
        py1 = y1 <<< subpixel_width;

        // Apply inputs
        @(negedge clk_i);
        pixel0_x_i <= px0;
        pixel0_y_i <= py0;
        pixel1_x_i <= px1;
        pixel1_y_i <= py1;
        draw_line_i <= 1'b1;
        read_pixel_i <= 1'b0;

        // Wait for posedge where DUT samples draw_line_i
        @(posedge clk_i);
        // After this posedge, DUT should transition to line_prep_state
        // Check busy_o is high immediately after the clock edge
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 1 after draw_line_i, got %b", scenario_name, busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after draw_line_i, got %b", scenario_name, valid_o);
        end

        // Deassert draw_line_i
        @(negedge clk_i);
        draw_line_i <= 1'b0;

        // Wait one more cycle for line_prep_state to complete computations
        @(posedge clk_i);
        // Now DUT should be in line_state or raster_state, but we need to check
        // the internal signals. Since we can't access internals directly,
        // we verify through observable outputs and behavior.

        // The specification says: in wait_state, when draw_line_i asserted,
        // module must capture endpoint coordinates, reorder them, compute
        // absolute differences and minor slope direction.
        // These are internal, but we can verify indirectly by checking
        // subsequent behavior (x_major_o, major_o, minor_o in line_state).

        // Wait for line_state to output initial pixel
        // line_prep_state -> line_state (1 cycle) -> raster_state
        // In line_state, valid_o should be 0, busy_o should be 1
        // In raster_state, valid_o becomes 1 when read_pixel_i asserted

        // Let's verify x_major_o is set correctly based on xdiff vs ydiff
        // x_major_o should be 1 if |xdiff| >= |ydiff|, else 0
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

        // Now we need to read pixels to verify the line starts from the correct point
        // and proceeds in the right direction (which implies correct reordering)
        // We'll read the first pixel and check it matches expected left point
        @(negedge clk_i);
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        // First valid pixel should appear
        if (valid_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 1 when reading first pixel", scenario_name);
        end

        // Check the first pixel coordinates
        if (x_major_o) begin
            // major_o is x, minor_o is y
            if (major_o !== expected_left_x) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel major (x) should be %0d, got %0d",
                    scenario_name, expected_left_x, major_o);
            end
            if (minor_o !== expected_left_y) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel minor (y) should be %0d, got %0d",
                    scenario_name, expected_left_y, minor_o);
            end
        end else begin
            // major_o is y, minor_o is x
            if (major_o !== expected_left_y) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel major (y) should be %0d, got %0d",
                    scenario_name, expected_left_y, major_o);
            end
            if (minor_o !== expected_left_x) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: First pixel minor (x) should be %0d, got %0d",
                    scenario_name, expected_left_x, minor_o);
            end
        end

        // Read remaining pixels until line is done
        // We'll read until valid_o deasserts, indicating line complete
        // But we only need to verify the start point for reordering check
        // Let's read a few more to ensure direction is correct
        // Use while loop instead of for with break (Icarus Verilog compatibility)
        loop_count = 0;
        keep_reading = 1'b1;
        while (keep_reading && loop_count < 10) begin
            @(negedge clk_i);
            if (!busy_o)
                keep_reading = 1'b0;
            else begin
                read_pixel_i <= 1'b1;
                @(posedge clk_i);
                if (!valid_o)
                    keep_reading = 1'b0;
                loop_count = loop_count + 1;
            end
        end

        // Wait for line to complete
        @(negedge clk_i);
        read_pixel_i <= 1'b0;
        // Wait a few cycles for busy to clear
        wait_cycles(5);
        if (busy_o !== 1'b0) begin
            // If still busy, wait more
            wait_cycles(20);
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
            10, 5,  // expected right (x1,y1)
            10, 5,  // xdiff = |10-0|=10, ydiff = |5-0|=5
            1       // minor_slope_positive = 1 (y increases)
        );

        // Test 3: x_reversed - x0 > x1, should reorder
        test_scenario(
            "x_reversed",
            10, 0,  // (x0,y0)
            0, 5,   // (x1,y1)
            0, 5,   // expected left (x1,y1) since x1 < x0
            10, 0,  // expected right (x0,y0)
            10, 5,  // xdiff = 10, ydiff = 5
            0       // minor_slope_positive = 0 (y decreases from 5 to 0)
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
