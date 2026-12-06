// Testbench for REQ_RASTER_STEP_NEG_SLOPE
// Verifies negative slope handling in raster_state for both x-major and y-major lines
// Covers: neg_slope_y_major, neg_slope_x_major, neg_slope_inc_minor, neg_slope_no_inc_minor

`timescale 1ns / 1ps

module tb_REQ_RASTER_STEP_NEG_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam SUBWIDTH = SUBPIXEL_WIDTH;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel1_x_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel1_y_i;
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

    // Task to apply reset and initialize all inputs
    task automatic apply_reset();
        rst_i = 1'b1;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;
        repeat(2) @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);
    endtask

    // Task to initiate line drawing and wait for DUT to accept the request
    task automatic start_line(
        input signed [POINT_WIDTH-1:-SUBWIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBWIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBWIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBWIDTH] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        // Wait for busy to assert, indicating DUT accepted the request
        while (!busy_o) @(posedge clk_i);
    endtask

    // Task to read the next valid pixel from the DUT
    // Returns 1 if a pixel was read, 0 if the line is complete (busy deasserted)
    task automatic read_next_pixel(
        output logic signed [POINT_WIDTH-1:0] major,
        output logic signed [POINT_WIDTH-1:0] minor,
        output logic success
    );
        success = 1'b0;
        major = '0;
        minor = '0;
        // If DUT is no longer busy and no valid pending, line is done
        if (!busy_o && !valid_o) begin
            success = 1'b0;
            return;
        end
        // Pulse read_pixel_i to request next pixel
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        // Wait for valid_o to assert
        while (!valid_o && busy_o) @(posedge clk_i);
        if (valid_o) begin
            major = major_o;
            minor = minor_o;
            success = 1'b1;
            @(posedge clk_i); // consume the valid cycle
        end
    endtask

    // Task to read all remaining pixels and return them in a queue
    // Also verifies busy_o deasserts at the end
    task automatic read_all_pixels(
        output logic signed [POINT_WIDTH-1:0] majors[$],
        output logic signed [POINT_WIDTH-1:0] minors[$]
    );
        logic signed [POINT_WIDTH-1:0] maj, min;
        logic ok;
        majors = {};
        minors = {};
        forever begin
            read_next_pixel(maj, min, ok);
            if (!ok) break;
            majors.push_back(maj);
            minors.push_back(min);
        end
        // After all pixels read, busy should be low
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected busy_o=0 after all pixels read, got %b", busy_o);
        end
    endtask

    // Test: neg_slope_y_major
    // Y-major line with negative minor slope: major (y) should decrement, minor (x) should decrement when error condition met
    task automatic test_neg_slope_y_major();
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        $display("Test: neg_slope_y_major");
        apply_reset();
        // Line from (2, 5) to (0, 0): dx = -2, dy = -5 => y-major, negative slope
        start_line(16'sd2 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        // Check x_major_o
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected x_major_o=0, got %b", x_major_o);
        end

        read_all_pixels(majors, minors);

        // Expected sequence (Bresenham y-major, neg slope):
        // delta_major=5, delta_minor=2, eps starts 0
        // Step 0: (5,2) - initial from line_state
        // Step 1: eps_delta_minor=2 < 5 => no minor dec, eps=2, major=4, minor=2
        // Step 2: eps=2, eps_delta_minor=4 < 5 => no minor dec, eps=4, major=3, minor=2
        // Step 3: eps=4, eps_delta_minor=6 >= 5 => minor dec, eps=1, major=2, minor=1
        // Step 4: eps=1, eps_delta_minor=3 < 5 => no minor dec, eps=3, major=1, minor=1
        // Step 5: eps=3, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=0, minor=0
        if (majors.size() != 6) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected 6 pixels, got %0d", majors.size());
        end

        if (majors[0] !== 16'sd5 || minors[0] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 0 expected (5,2), got (%0d,%0d)", majors[0], minors[0]);
        end
        if (majors[1] !== 16'sd4 || minors[1] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 1 expected (4,2), got (%0d,%0d)", majors[1], minors[1]);
        end
        if (majors[2] !== 16'sd3 || minors[2] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 2 expected (3,2), got (%0d,%0d)", majors[2], minors[2]);
        end
        if (majors[3] !== 16'sd2 || minors[3] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 3 expected (2,1), got (%0d,%0d)", majors[3], minors[3]);
        end
        if (majors[4] !== 16'sd1 || minors[4] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 4 expected (1,1), got (%0d,%0d)", majors[4], minors[4]);
        end
        if (majors[5] !== 16'sd0 || minors[5] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 5 expected (0,0), got (%0d,%0d)", majors[5], minors[5]);
        end

        $display("  neg_slope_y_major PASSED");
    endtask

    // Test: neg_slope_x_major
    // X-major line with negative minor slope: major (x) should increment, minor (y) should decrement when error condition met
    task automatic test_neg_slope_x_major();
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        $display("Test: neg_slope_x_major");
        apply_reset();
        // Line from (0, 5) to (5, 0): dx = 5, dy = -5 => x-major, negative slope
        start_line(16'sd0 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected x_major_o=1, got %b", x_major_o);
        end

        read_all_pixels(majors, minors);

        // Expected: delta_major=5, delta_minor=5, eps starts 0
        // Step 0: (0,5)
        // Step 1: eps_delta_minor=5 >= 5 => minor dec, eps=0, major=1, minor=4
        // Step 2: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=2, minor=3
        // Step 3: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=3, minor=2
        // Step 4: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=4, minor=1
        // Step 5: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=5, minor=0
        if (majors.size() != 6) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected 6 pixels, got %0d", majors.size());
        end

        if (majors[0] !== 16'sd0 || minors[0] !== 16'sd5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 0 expected (0,5), got (%0d,%0d)", majors[0], minors[0]);
        end
        if (majors[1] !== 16'sd1 || minors[1] !== 16'sd4) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 1 expected (1,4), got (%0d,%0d)", majors[1], minors[1]);
        end
        if (majors[2] !== 16'sd2 || minors[2] !== 16'sd3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 2 expected (2,3), got (%0d,%0d)", majors[2], minors[2]);
        end
        if (majors[3] !== 16'sd3 || minors[3] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 3 expected (3,2), got (%0d,%0d)", majors[3], minors[3]);
        end
        if (majors[4] !== 16'sd4 || minors[4] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 4 expected (4,1), got (%0d,%0d)", majors[4], minors[4]);
        end
        if (majors[5] !== 16'sd5 || minors[5] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 5 expected (5,0), got (%0d,%0d)", majors[5], minors[5]);
        end

        $display("  neg_slope_x_major PASSED");
    endtask

    // Test: neg_slope_inc_minor
    // Specifically verify that minor coordinate decrements when error condition is met
    task automatic test_neg_slope_inc_minor();
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        $display("Test: neg_slope_inc_minor");
        apply_reset();
        // Line from (1, 3) to (0, 0): dx=-1, dy=-3 => y-major, minor_slope_positive=0
        // delta_major=3, delta_minor=1
        start_line(16'sd1 << SUBWIDTH, 16'sd3 << SUBWIDTH, 16'sd0 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected x_major_o=0");
        end

        read_all_pixels(majors, minors);

        // Expected:
        // Step 0: (3,1)
        // Step 1: eps_delta_minor=1 < 3 => no minor dec, eps=1, major=2, minor=1
        // Step 2: eps=1, eps_delta_minor=2 < 3 => no minor dec, eps=2, major=1, minor=1
        // Step 3: eps=2, eps_delta_minor=3 >= 3 => minor dec, eps=0, major=0, minor=0
        if (majors.size() != 4) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected 4 pixels, got %0d", majors.size());
        end

        if (majors[0] !== 16'sd3 || minors[0] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 0 expected (3,1), got (%0d,%0d)", majors[0], minors[0]);
        end
        if (majors[1] !== 16'sd2 || minors[1] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 1 expected (2,1) - no minor decrement, got (%0d,%0d)", majors[1], minors[1]);
        end
        if (majors[2] !== 16'sd1 || minors[2] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 2 expected (1,1) - no minor decrement, got (%0d,%0d)", majors[2], minors[2]);
        end
        if (majors[3] !== 16'sd0 || minors[3] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 3 expected (0,0) - minor decremented, got (%0d,%0d)", majors[3], minors[3]);
        end

        $display("  neg_slope_inc_minor PASSED");
    endtask

    // Test: neg_slope_no_inc_minor
    // Verify that minor coordinate does NOT decrement when error condition is not met
    task automatic test_neg_slope_no_inc_minor();
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        $display("Test: neg_slope_no_inc_minor");
        apply_reset();
        // Line from (0, 2) to (5, 0): dx=5, dy=-2 => x-major, delta_major=5, delta_minor=2
        start_line(16'sd0 << SUBWIDTH, 16'sd2 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected x_major_o=1");
        end

        read_all_pixels(majors, minors);

        // Expected:
        // Step 0: (0,2)
        // Step 1: eps_delta_minor=2 < 5 => no minor dec, eps=2, major=1, minor=2
        // Step 2: eps=2, eps_delta_minor=4 < 5 => no minor dec, eps=4, major=2, minor=2
        // Step 3: eps=4, eps_delta_minor=6 >= 5 => minor dec, eps=1, major=3, minor=1
        // Step 4: eps=1, eps_delta_minor=3 < 5 => no minor dec, eps=3, major=4, minor=1
        // Step 5: eps=3, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=5, minor=0
        if (majors.size() != 6) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected 6 pixels, got %0d", majors.size());
        end

        if (majors[0] !== 16'sd0 || minors[0] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 0 expected (0,2), got (%0d,%0d)", majors[0], minors[0]);
        end
        if (majors[1] !== 16'sd1 || minors[1] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 1 expected (1,2) - no minor decrement, got (%0d,%0d)", majors[1], minors[1]);
        end
        if (majors[2] !== 16'sd2 || minors[2] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 2 expected (2,2) - no minor decrement, got (%0d,%0d)", majors[2], minors[2]);
        end
        if (majors[3] !== 16'sd3 || minors[3] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 3 expected (3,1) - minor decremented, got (%0d,%0d)", majors[3], minors[3]);
        end
        if (majors[4] !== 16'sd4 || minors[4] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 4 expected (4,1) - no minor decrement, got (%0d,%0d)", majors[4], minors[4]);
        end
        if (majors[5] !== 16'sd5 || minors[5] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 5 expected (5,0) - minor decremented, got (%0d,%0d)", majors[5], minors[5]);
        end

        $display("  neg_slope_no_inc_minor PASSED");
    endtask

    // Main test sequence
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
        repeat(2) @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);

        // Run all tests
        test_neg_slope_y_major();
        test_neg_slope_x_major();
        test_neg_slope_inc_minor();
        test_neg_slope_no_inc_minor();

        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        $finish;
    end

endmodule
