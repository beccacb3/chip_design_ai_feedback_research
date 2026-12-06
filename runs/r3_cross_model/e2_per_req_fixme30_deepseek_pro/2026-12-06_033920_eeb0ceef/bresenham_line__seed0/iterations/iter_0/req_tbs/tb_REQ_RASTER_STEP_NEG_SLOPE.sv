// Testbench for REQ_RASTER_STEP_NEG_SLOPE
// Verifies negative slope handling in raster_state for both x-major and y-major lines
// Covers: neg_slope_y_major, neg_slope_x_major, neg_slope_inc_minor, neg_slope_no_inc_minor

`timescale 1ns / 1ps

module tb_REQ_RASTER_STEP_NEG_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam WAIT_STATE = 0;
    localparam LINE_PREP_STATE = 1;
    localparam LINE_STATE = 2;
    localparam RASTER_STATE = 3;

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

    // Local helper for subpixel width
    localparam SUBWIDTH = SUBPIXEL_WIDTH;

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

    // Task to apply reset
    task automatic apply_reset();
        rst_i = 1'b1;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;
        @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);
    endtask

    // Task to initiate line drawing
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
        // Wait for busy to go high then low (line prep + line state)
        while (!busy_o) @(posedge clk_i);
        while (busy_o) @(posedge clk_i);
    endtask

    // Task to read next pixel
    task automatic read_pixel(output logic signed [POINT_WIDTH-1:0] major, output logic signed [POINT_WIDTH-1:0] minor);
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        // Wait for valid
        while (!valid_o) @(posedge clk_i);
        major = major_o;
        minor = minor_o;
        @(posedge clk_i); // consume the valid cycle
    endtask

    // Test: neg_slope_y_major
    // Y-major line with negative minor slope: major (y) should decrement, minor (x) should decrement when error condition met
    task automatic test_neg_slope_y_major();
        logic signed [POINT_WIDTH-1:0] exp_major, exp_minor;
        logic signed [POINT_WIDTH-1:0] read_major, read_minor;
        integer i;
        // Line from (2, 5) to (0, 0): dx = -2, dy = -5 => y-major, negative slope
        // delta_major = 5, delta_minor = 2, minor_slope_positive = 0
        // Starting point: left_pixel = (2,5), right_pixel = (0,0) after reorder?
        // DUT reorders so drawing proceeds from larger major to smaller major (since major decrements for y-major neg slope)
        // Actually for y-major, major is y. y goes from 5 down to 0.
        // Expected sequence (Bresenham):
        // eps starts at 0? Let's trace DUT behavior.
        // We'll just check that major decrements each step and minor decrements when error condition met.
        $display("Test: neg_slope_y_major");
        apply_reset();
        start_line(16'sd2 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        // Check x_major_o
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected x_major_o=0, got %b", x_major_o);
        end

        // Read all pixels
        // Expected: (2,5), (1,4), (1,3), (0,2), (0,1), (0,0) - but need to verify with actual algorithm
        // Let's compute expected using software model
        // dx = -2, dy = -5, x0=2, y0=5, x1=0, y1=0
        // y-major, neg slope
        // delta_major = 5, delta_minor = 2
        // eps starts at 0? DUT: eps <= 0 in line_prep_state
        // In raster_state, major decrements each step (y-major, neg slope)
        // minor decrements when eps + delta_minor >= delta_major? Let's trace DUT logic:
        // eps_delta_minor = eps + delta_minor
        // if (eps_delta_minor >= delta_major) begin
        //    minor <= minor - 1; (for neg slope)
        //    eps <= eps_delta_minor - delta_major;
        // end else begin
        //    eps <= eps_delta_minor;
        // end
        // major decrements unconditionally for y-major neg slope

        // Step 0: initial pixel from line_state: major=5, minor=2
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd5 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 0 expected (5,2), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 1: eps=0, delta_minor=2, delta_major=5
        // eps_delta_minor = 2 < 5 => no minor inc, eps=2, major=4
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd4 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 1 expected (4,2), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 2: eps=2, eps_delta_minor=4 < 5 => no minor inc, eps=4, major=3
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd3 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 2 expected (3,2), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 3: eps=4, eps_delta_minor=6 >= 5 => minor dec, eps=6-5=1, major=2, minor=1
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd2 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 3 expected (2,1), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 4: eps=1, eps_delta_minor=3 < 5 => no minor inc, eps=3, major=1
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd1 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 4 expected (1,1), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 5: eps=3, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=0, minor=0
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd0 || read_minor !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Pixel 5 expected (0,0), got (%0d,%0d)", read_major, read_minor);
        end

        // Should be done, busy low
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected busy_o=0 after line complete");
        end
        $display("  neg_slope_y_major PASSED");
    endtask

    // Test: neg_slope_x_major
    // X-major line with negative minor slope: major (x) should increment, minor (y) should decrement when error condition met
    task automatic test_neg_slope_x_major();
        logic signed [POINT_WIDTH-1:0] read_major, read_minor;
        // Line from (0, 5) to (5, 0): dx = 5, dy = -5 => x-major, negative slope
        // delta_major = 5, delta_minor = 5, minor_slope_positive = 0
        // Expected: major increments, minor decrements when error condition met
        $display("Test: neg_slope_x_major");
        apply_reset();
        start_line(16'sd0 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected x_major_o=1, got %b", x_major_o);
        end

        // Step 0: initial pixel (0,5)
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd0 || read_minor !== 16'sd5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 0 expected (0,5), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 1: eps=0, delta_minor=5, delta_major=5
        // eps_delta_minor = 5 >= 5 => minor dec, eps=0, major=1, minor=4
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd1 || read_minor !== 16'sd4) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 1 expected (1,4), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 2: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=2, minor=3
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd2 || read_minor !== 16'sd3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 2 expected (2,3), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 3: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=3, minor=2
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd3 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 3 expected (3,2), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 4: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=4, minor=1
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd4 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 4 expected (4,1), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 5: eps=0, eps_delta_minor=5 >= 5 => minor dec, eps=0, major=5, minor=0
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd5 || read_minor !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Pixel 5 expected (5,0), got (%0d,%0d)", read_major, read_minor);
        end

        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected busy_o=0 after line complete");
        end
        $display("  neg_slope_x_major PASSED");
    endtask

    // Test: neg_slope_inc_minor
    // Specifically verify that minor coordinate decrements when error condition is met
    task automatic test_neg_slope_inc_minor();
        logic signed [POINT_WIDTH-1:0] read_major, read_minor;
        // Use y-major line where we know minor will decrement at specific step
        // Line from (0, 3) to (1, 0): dx=1, dy=-3 => y-major, delta_major=3, delta_minor=1
        // eps starts 0
        // Step 0: (0,3)
        // Step 1: eps_delta_minor=1 < 3 => no minor dec, eps=1, major=2, minor=0
        // Step 2: eps_delta_minor=2 < 3 => no minor dec, eps=2, major=1, minor=0
        // Step 3: eps_delta_minor=3 >= 3 => minor dec, eps=0, major=0, minor=-1? Wait, minor starts at 0, decrements to -1?
        // Actually line from (0,3) to (1,0): x goes 0 to 1, y goes 3 to 0.
        // DUT reorders? left_pixel_x = 0, left_pixel_y = 3, right_pixel_x = 1, right_pixel_y = 0
        // x_major = 0 (y-major), minor_slope_positive = 1? dx=1 positive, so minor_slope_positive = 1 for y-major?
        // Wait, for y-major, minor is x. dx = 1 > 0, so minor_slope_positive = 1. That's positive slope, not negative.
        // We need negative minor slope. Let's use line from (1, 3) to (0, 0): dx=-1, dy=-3 => y-major, minor_slope_positive=0
        // Step 0: (1,3)
        // Step 1: eps=0, delta_minor=1, delta_major=3, eps_delta_minor=1 < 3 => no minor dec, eps=1, major=2, minor=1
        // Step 2: eps=1, eps_delta_minor=2 < 3 => no minor dec, eps=2, major=1, minor=1
        // Step 3: eps=2, eps_delta_minor=3 >= 3 => minor dec, eps=0, major=0, minor=0
        $display("Test: neg_slope_inc_minor");
        apply_reset();
        start_line(16'sd1 << SUBWIDTH, 16'sd3 << SUBWIDTH, 16'sd0 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected x_major_o=0");
        end

        // Step 0
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd3 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 0 expected (3,1), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 1: no minor decrement
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd2 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 1 expected (2,1) - no minor decrement, got (%0d,%0d)", read_major, read_minor);
        end

        // Step 2: no minor decrement
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd1 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 2 expected (1,1) - no minor decrement, got (%0d,%0d)", read_major, read_minor);
        end

        // Step 3: minor decrements
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd0 || read_minor !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Pixel 3 expected (0,0) - minor decremented, got (%0d,%0d)", read_major, read_minor);
        end

        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected busy_o=0 after line complete");
        end
        $display("  neg_slope_inc_minor PASSED");
    endtask

    // Test: neg_slope_no_inc_minor
    // Verify that minor coordinate does NOT decrement when error condition is not met
    task automatic test_neg_slope_no_inc_minor();
        logic signed [POINT_WIDTH-1:0] read_major, read_minor;
        // Use x-major line with negative minor slope where error condition not met for several steps
        // Line from (0, 2) to (5, 0): dx=5, dy=-2 => x-major, delta_major=5, delta_minor=2
        // eps starts 0
        // Step 0: (0,2)
        // Step 1: eps_delta_minor=2 < 5 => no minor dec, eps=2, major=1, minor=2
        // Step 2: eps_delta_minor=4 < 5 => no minor dec, eps=4, major=2, minor=2
        // Step 3: eps_delta_minor=6 >= 5 => minor dec, eps=1, major=3, minor=1
        // Step 4: eps_delta_minor=3 < 5 => no minor dec, eps=3, major=4, minor=1
        // Step 5: eps_delta_minor=5 >= 5 => minor dec, eps=0, major=5, minor=0
        $display("Test: neg_slope_no_inc_minor");
        apply_reset();
        start_line(16'sd0 << SUBWIDTH, 16'sd2 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected x_major_o=1");
        end

        // Step 0
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd0 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 0 expected (0,2), got (%0d,%0d)", read_major, read_minor);
        end

        // Step 1: no minor decrement
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd1 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 1 expected (1,2) - no minor decrement, got (%0d,%0d)", read_major, read_minor);
        end

        // Step 2: no minor decrement
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd2 || read_minor !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 2 expected (2,2) - no minor decrement, got (%0d,%0d)", read_major, read_minor);
        end

        // Step 3: minor decrements
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd3 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 3 expected (3,1) - minor decremented, got (%0d,%0d)", read_major, read_minor);
        end

        // Step 4: no minor decrement
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd4 || read_minor !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 4 expected (4,1) - no minor decrement, got (%0d,%0d)", read_major, read_minor);
        end

        // Step 5: minor decrements
        read_pixel(read_major, read_minor);
        if (read_major !== 16'sd5 || read_minor !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Pixel 5 expected (5,0) - minor decremented, got (%0d,%0d)", read_major, read_minor);
        end

        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected busy_o=0 after line complete");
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
