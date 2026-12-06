module tb_REQ_RASTER_STEP_POS_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // DUT signals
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

    // Helper function to convert integer to fixed-point
    function automatic logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] to_fixed(input integer val);
        return val <<< SUBPIXEL_WIDTH;
    endfunction

    // Task to reset the DUT
    task automatic reset_dut();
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

    // Task to initiate a line drawing operation and wait for busy
    task automatic start_line(
        input integer x0, y0, x1, y1
    );
        pixel0_x_i <= to_fixed(x0);
        pixel0_y_i <= to_fixed(y0);
        pixel1_x_i <= to_fixed(x1);
        pixel1_y_i <= to_fixed(y1);
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        // Wait for busy to go high (DUT enters line_prep_state)
        @(posedge clk_i);
        while (busy_o !== 1'b1) @(posedge clk_i);
    endtask

    // Task to read a pixel and verify coordinates
    task automatic read_and_check(
        input integer expected_major,
        input integer expected_minor,
        input integer expected_x_major,
        input string scenario
    );
        // Assert read_pixel_i
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        read_pixel_i <= 1'b0;
        // Wait for valid_o to be asserted
        @(posedge clk_i);
        while (valid_o !== 1'b1) @(posedge clk_i);

        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: x_major_o mismatch. Expected %0d, got %0d",
                   scenario, expected_x_major, x_major_o);
        end
        if (major_o !== expected_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: major_o mismatch. Expected %0d, got %0d",
                   scenario, expected_major, major_o);
        end
        if (minor_o !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: minor_o mismatch. Expected %0d, got %0d",
                   scenario, expected_minor, minor_o);
        end
    endtask

    // Task to verify no more pixels are available
    task automatic check_no_more_pixels(input string scenario);
        // After last pixel read, valid_o should deassert
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        read_pixel_i <= 1'b0;
        @(posedge clk_i);
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: valid_o should be deasserted after last pixel", scenario);
        end
        // busy_o should eventually deassert
        while (busy_o !== 1'b0) @(posedge clk_i);
    endtask

    // =====================================================================
    // Test: pos_slope_x_major
    // Line from (0,0) to (3,2). X is major, positive minor slope.
    // delta_major=3, delta_minor=2
    // Standard Bresenham: initial error = 2*delta_minor - delta_major = 4-3 = 1
    // Decision: if error >= 0, increment minor and error += 2*(delta_minor - delta_major)
    //           else error += 2*delta_minor
    // Step 0: (0,0) initial, error=1
    // Step 1: major=1, error=1 >= 0 -> minor=1, error += 2*(2-3) = 1-2 = -1 -> (1,1)
    // Step 2: major=2, error=-1 < 0 -> minor=1, error += 2*2 = -1+4 = 3 -> (2,1)
    // Step 3: major=3, error=3 >= 0 -> minor=2, error += 2*(2-3) = 3-2 = 1 -> (3,2)
    // Expected pixels: (0,0), (1,1), (2,1), (3,2)
    // =====================================================================
    task automatic test_pos_slope_x_major();
        string scenario;
        scenario = "pos_slope_x_major";

        $display("Running test: %s", scenario);
        reset_dut();
        start_line(0, 0, 3, 2);

        // First pixel: (0,0)
        read_and_check(0, 0, 1'b1, scenario);
        // Second pixel: (1,1) - minor increment
        read_and_check(1, 1, 1'b1, scenario);
        // Third pixel: (2,1) - no minor increment
        read_and_check(2, 1, 1'b1, scenario);
        // Fourth pixel: (3,2) - minor increment
        read_and_check(3, 2, 1'b1, scenario);

        check_no_more_pixels(scenario);
    endtask

    // =====================================================================
    // Test: pos_slope_y_major
    // Line from (0,0) to (2,3). Y is major, positive minor slope.
    // delta_major=3, delta_minor=2, x_major_o=0
    // major_o tracks Y, minor_o tracks X
    // Same Bresenham steps as x_major case above
    // Expected pixels: (major,minor) = (0,0), (1,1), (2,1), (3,2)
    // =====================================================================
    task automatic test_pos_slope_y_major();
        string scenario;
        scenario = "pos_slope_y_major";

        $display("Running test: %s", scenario);
        reset_dut();
        start_line(0, 0, 2, 3);

        // First pixel: (0,0)
        read_and_check(0, 0, 1'b0, scenario);
        // Second pixel: (1,1) - minor increment
        read_and_check(1, 1, 1'b0, scenario);
        // Third pixel: (2,1) - no minor increment
        read_and_check(2, 1, 1'b0, scenario);
        // Fourth pixel: (3,2) - minor increment
        read_and_check(3, 2, 1'b0, scenario);

        check_no_more_pixels(scenario);
    endtask

    // =====================================================================
    // Test: pos_slope_inc_minor
    // Line from (0,0) to (2,2). X major, slope = 1.
    // delta_major=2, delta_minor=2
    // initial error = 2*2 - 2 = 2
    // Step 0: (0,0), error=2
    // Step 1: major=1, error=2 >= 0 -> minor=1, error += 2*(2-2) = 2 -> (1,1)
    // Step 2: major=2, error=2 >= 0 -> minor=2, error += 0 = 2 -> (2,2)
    // Expected: (0,0), (1,1), (2,2)
    // =====================================================================
    task automatic test_pos_slope_inc_minor();
        string scenario;
        scenario = "pos_slope_inc_minor";

        $display("Running test: %s", scenario);
        reset_dut();
        start_line(0, 0, 2, 2);

        // First pixel: (0,0)
        read_and_check(0, 0, 1'b1, scenario);
        // Second pixel: (1,1) - minor incremented
        read_and_check(1, 1, 1'b1, scenario);
        // Third pixel: (2,2) - minor incremented
        read_and_check(2, 2, 1'b1, scenario);

        check_no_more_pixels(scenario);
    endtask

    // =====================================================================
    // Test: pos_slope_no_inc_minor
    // Line from (0,0) to (3,1). X major, slope = 1/3.
    // delta_major=3, delta_minor=1
    // initial error = 2*1 - 3 = -1
    // Step 0: (0,0), error=-1
    // Step 1: major=1, error=-1 < 0 -> minor=0, error += 2*1 = 1 -> (1,0)
    // Step 2: major=2, error=1 >= 0 -> minor=1, error += 2*(1-3) = 1-4 = -3 -> (2,1)
    // Step 3: major=3, error=-3 < 0 -> minor=1, error += 2*1 = -1 -> (3,1)
    // Expected: (0,0), (1,0), (2,1), (3,1)
    // =====================================================================
    task automatic test_pos_slope_no_inc_minor();
        string scenario;
        scenario = "pos_slope_no_inc_minor";

        $display("Running test: %s", scenario);
        reset_dut();
        start_line(0, 0, 3, 1);

        // First pixel: (0,0)
        read_and_check(0, 0, 1'b1, scenario);
        // Second pixel: (1,0) - no minor increment
        read_and_check(1, 0, 1'b1, scenario);
        // Third pixel: (2,1) - minor incremented
        read_and_check(2, 1, 1'b1, scenario);
        // Fourth pixel: (3,1) - no minor increment
        read_and_check(3, 1, 1'b1, scenario);

        check_no_more_pixels(scenario);
    endtask

    // =====================================================================
    // Test: pos_slope_y_major_inc_minor
    // Y-major line where minor increments every step.
    // Line from (0,0) to (2,2). Y major, slope = 1.
    // delta_major=2, delta_minor=2, x_major_o=0
    // major_o tracks Y, minor_o tracks X
    // Expected: (0,0), (1,1), (2,2)
    // =====================================================================
    task automatic test_pos_slope_y_major_inc_minor();
        string scenario;
        scenario = "pos_slope_y_major_inc_minor";

        $display("Running test: %s", scenario);
        reset_dut();
        start_line(0, 0, 2, 2);

        // First pixel: (0,0)
        read_and_check(0, 0, 1'b0, scenario);
        // Second pixel: (1,1) - minor incremented
        read_and_check(1, 1, 1'b0, scenario);
        // Third pixel: (2,2) - minor incremented
        read_and_check(2, 2, 1'b0, scenario);

        check_no_more_pixels(scenario);
    endtask

    // =====================================================================
    // Test: pos_slope_y_major_no_inc_minor
    // Y-major line where minor does NOT increment every step.
    // Line from (0,0) to (1,3). Y major, slope = 1/3.
    // delta_major=3, delta_minor=1, x_major_o=0
    // major_o tracks Y, minor_o tracks X
    // initial error = 2*1 - 3 = -1
    // Step 0: (0,0), error=-1
    // Step 1: major=1, error=-1 < 0 -> minor=0, error += 2*1 = 1 -> (1,0)
    // Step 2: major=2, error=1 >= 0 -> minor=1, error += 2*(1-3) = 1-4 = -3 -> (2,1)
    // Step 3: major=3, error=-3 < 0 -> minor=1, error += 2*1 = -1 -> (3,1)
    // Expected: (0,0), (1,0), (2,1), (3,1)
    // =====================================================================
    task automatic test_pos_slope_y_major_no_inc_minor();
        string scenario;
        scenario = "pos_slope_y_major_no_inc_minor";

        $display("Running test: %s", scenario);
        reset_dut();
        start_line(0, 0, 1, 3);

        // First pixel: (0,0)
        read_and_check(0, 0, 1'b0, scenario);
        // Second pixel: (1,0) - no minor increment
        read_and_check(1, 0, 1'b0, scenario);
        // Third pixel: (2,1) - minor incremented
        read_and_check(2, 1, 1'b0, scenario);
        // Fourth pixel: (3,1) - no minor increment
        read_and_check(3, 1, 1'b0, scenario);

        check_no_more_pixels(scenario);
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;

        // Release reset
        @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);

        // Run all tests
        test_pos_slope_x_major();
        test_pos_slope_y_major();
        test_pos_slope_inc_minor();
        test_pos_slope_no_inc_minor();
        test_pos_slope_y_major_inc_minor();
        test_pos_slope_y_major_no_inc_minor();

        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end

endmodule
