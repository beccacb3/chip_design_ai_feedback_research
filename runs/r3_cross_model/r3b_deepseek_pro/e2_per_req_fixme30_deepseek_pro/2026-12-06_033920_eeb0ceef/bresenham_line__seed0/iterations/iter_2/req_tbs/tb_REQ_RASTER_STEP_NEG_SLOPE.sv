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
    task automatic apply_reset;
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
        logic done;
        majors = {};
        minors = {};
        done = 1'b0;
        while (!done) begin
            read_next_pixel(maj, min, ok);
            if (ok) begin
                majors.push_back(maj);
                minors.push_back(min);
            end else begin
                done = 1'b1;
            end
        end
        // After all pixels read, busy should be low
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected busy_o=0 after all pixels read, got %b", busy_o);
        end
    endtask

    // Helper function to check if a value is within a signed range
    function automatic logic signed_lt(
        input logic signed [POINT_WIDTH-1:0] a,
        input logic signed [POINT_WIDTH-1:0] b
    );
        return a < b;
    endfunction

    function automatic logic signed_gt(
        input logic signed [POINT_WIDTH-1:0] a,
        input logic signed [POINT_WIDTH-1:0] b
    );
        return a > b;
    endfunction

    // Test: neg_slope_y_major
    // Y-major line with negative minor slope: major (y) should decrement, minor (x) should decrement when error condition met
    task automatic test_neg_slope_y_major;
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        int i;
        logic signed [POINT_WIDTH-1:0] prev_major;
        logic signed [POINT_WIDTH-1:0] prev_minor;
        $display("Test: neg_slope_y_major");
        apply_reset();
        // Line from (2, 5) to (0, 0): dx = -2, dy = -5 => y-major, negative slope
        start_line(16'sd2 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        // Check x_major_o
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected x_major_o=0, got %b", x_major_o);
        end

        read_all_pixels(majors, minors);

        // Verify we got at least 2 pixels (start and end)
        if (majors.size() < 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Expected at least 2 pixels, got %0d", majors.size());
        end

        // Verify first pixel matches start point (y=5, x=2)
        if (majors[0] !== 16'sd5 || minors[0] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: First pixel expected (5,2), got (%0d,%0d)", majors[0], minors[0]);
        end

        // Verify last pixel matches end point (y=0, x=0)
        if (majors[majors.size()-1] !== 16'sd0 || minors[minors.size()-1] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Last pixel expected (0,0), got (%0d,%0d)", majors[majors.size()-1], minors[minors.size()-1]);
        end

        // Verify major (y) decrements each step for y-major
        prev_major = majors[0];
        for (i = 1; i < majors.size(); i++) begin
            if (majors[i] !== prev_major - 16'sd1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Major should decrement by 1 each step. Step %0d: prev=%0d, curr=%0d", i, prev_major, majors[i]);
            end
            prev_major = majors[i];
        end

        // Verify minor (x) never increments (negative slope means minor should stay same or decrement)
        prev_minor = minors[0];
        for (i = 1; i < minors.size(); i++) begin
            if (signed_gt(minors[i], prev_minor)) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Minor should not increment for negative slope. Step %0d: prev=%0d, curr=%0d", i, prev_minor, minors[i]);
            end
            prev_minor = minors[i];
        end

        // Verify minor decrements at least once (error condition met at some point)
        // For a line from (2,5) to (0,0), minor must decrement from 2 to 0
        if (minors[minors.size()-1] >= minors[0]) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Minor should decrement overall from %0d to %0d", minors[0], minors[minors.size()-1]);
        end

        $display("  neg_slope_y_major PASSED");
    endtask

    // Test: neg_slope_x_major
    // X-major line with negative minor slope: major (x) should increment, minor (y) should decrement when error condition met
    task automatic test_neg_slope_x_major;
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        int i;
        logic signed [POINT_WIDTH-1:0] prev_major;
        logic signed [POINT_WIDTH-1:0] prev_minor;
        $display("Test: neg_slope_x_major");
        apply_reset();
        // Line from (0, 5) to (5, 0): dx = 5, dy = -5 => x-major, negative slope
        start_line(16'sd0 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected x_major_o=1, got %b", x_major_o);
        end

        read_all_pixels(majors, minors);

        // Verify we got at least 2 pixels
        if (majors.size() < 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Expected at least 2 pixels, got %0d", majors.size());
        end

        // Verify first pixel matches start point (x=0, y=5)
        if (majors[0] !== 16'sd0 || minors[0] !== 16'sd5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: First pixel expected (0,5), got (%0d,%0d)", majors[0], minors[0]);
        end

        // Verify last pixel matches end point (x=5, y=0)
        if (majors[majors.size()-1] !== 16'sd5 || minors[minors.size()-1] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Last pixel expected (5,0), got (%0d,%0d)", majors[majors.size()-1], minors[minors.size()-1]);
        end

        // Verify major (x) increments each step for x-major
        prev_major = majors[0];
        for (i = 1; i < majors.size(); i++) begin
            if (majors[i] !== prev_major + 16'sd1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Major should increment by 1 each step. Step %0d: prev=%0d, curr=%0d", i, prev_major, majors[i]);
            end
            prev_major = majors[i];
        end

        // Verify minor (y) never increments (negative slope means minor should stay same or decrement)
        prev_minor = minors[0];
        for (i = 1; i < minors.size(); i++) begin
            if (signed_gt(minors[i], prev_minor)) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Minor should not increment for negative slope. Step %0d: prev=%0d, curr=%0d", i, prev_minor, minors[i]);
            end
            prev_minor = minors[i];
        end

        // Verify minor decrements at least once
        if (minors[minors.size()-1] >= minors[0]) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Minor should decrement overall from %0d to %0d", minors[0], minors[minors.size()-1]);
        end

        $display("  neg_slope_x_major PASSED");
    endtask

    // Test: neg_slope_inc_minor
    // Specifically verify that minor coordinate decrements when error condition is met
    task automatic test_neg_slope_inc_minor;
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        int i;
        logic minor_decremented;
        $display("Test: neg_slope_inc_minor");
        apply_reset();
        // Line from (1, 3) to (0, 0): dx=-1, dy=-3 => y-major, minor_slope_positive=0
        // delta_major=3, delta_minor=1
        start_line(16'sd1 << SUBWIDTH, 16'sd3 << SUBWIDTH, 16'sd0 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected x_major_o=0");
        end

        read_all_pixels(majors, minors);

        // Verify we got at least 2 pixels
        if (majors.size() < 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Expected at least 2 pixels, got %0d", majors.size());
        end

        // Verify first pixel matches start point (y=3, x=1)
        if (majors[0] !== 16'sd3 || minors[0] !== 16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: First pixel expected (3,1), got (%0d,%0d)", majors[0], minors[0]);
        end

        // Verify last pixel matches end point (y=0, x=0)
        if (majors[majors.size()-1] !== 16'sd0 || minors[minors.size()-1] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Last pixel expected (0,0), got (%0d,%0d)", majors[majors.size()-1], minors[minors.size()-1]);
        end

        // Verify that minor decrements at some point (error condition met)
        minor_decremented = 1'b0;
        for (i = 1; i < minors.size(); i++) begin
            if (minors[i] < minors[i-1]) begin
                minor_decremented = 1'b1;
            end
        end
        if (!minor_decremented) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Minor should decrement at least once when error condition is met");
        end

        // Verify minor never increments
        for (i = 1; i < minors.size(); i++) begin
            if (signed_gt(minors[i], minors[i-1])) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Minor should not increment. Step %0d: prev=%0d, curr=%0d", i, minors[i-1], minors[i]);
            end
        end

        $display("  neg_slope_inc_minor PASSED");
    endtask

    // Test: neg_slope_no_inc_minor
    // Verify that minor coordinate does NOT decrement when error condition is not met
    task automatic test_neg_slope_no_inc_minor;
        logic signed [POINT_WIDTH-1:0] majors[$];
        logic signed [POINT_WIDTH-1:0] minors[$];
        int i;
        int steps_without_minor_change;
        $display("Test: neg_slope_no_inc_minor");
        apply_reset();
        // Line from (0, 2) to (5, 0): dx=5, dy=-2 => x-major, delta_major=5, delta_minor=2
        start_line(16'sd0 << SUBWIDTH, 16'sd2 << SUBWIDTH, 16'sd5 << SUBWIDTH, 16'sd0 << SUBWIDTH);

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected x_major_o=1");
        end

        read_all_pixels(majors, minors);

        // Verify we got at least 2 pixels
        if (majors.size() < 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected at least 2 pixels, got %0d", majors.size());
        end

        // Verify first pixel matches start point (x=0, y=2)
        if (majors[0] !== 16'sd0 || minors[0] !== 16'sd2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: First pixel expected (0,2), got (%0d,%0d)", majors[0], minors[0]);
        end

        // Verify last pixel matches end point (x=5, y=0)
        if (majors[majors.size()-1] !== 16'sd5 || minors[minors.size()-1] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Last pixel expected (5,0), got (%0d,%0d)", majors[majors.size()-1], minors[minors.size()-1]);
        end

        // Verify major (x) increments each step
        for (i = 1; i < majors.size(); i++) begin
            if (majors[i] !== majors[i-1] + 16'sd1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Major should increment by 1 each step. Step %0d: prev=%0d, curr=%0d", i, majors[i-1], majors[i]);
            end
        end

        // Verify minor never increments
        for (i = 1; i < minors.size(); i++) begin
            if (signed_gt(minors[i], minors[i-1])) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Minor should not increment. Step %0d: prev=%0d, curr=%0d", i, minors[i-1], minors[i]);
            end
        end

        // Verify there are consecutive steps where minor does NOT change
        // (error condition not met, so minor stays same)
        steps_without_minor_change = 0;
        for (i = 1; i < minors.size(); i++) begin
            if (minors[i] == minors[i-1]) begin
                steps_without_minor_change++;
            end
        end
        if (steps_without_minor_change == 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Expected some steps where minor does not change (error condition not met)");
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
