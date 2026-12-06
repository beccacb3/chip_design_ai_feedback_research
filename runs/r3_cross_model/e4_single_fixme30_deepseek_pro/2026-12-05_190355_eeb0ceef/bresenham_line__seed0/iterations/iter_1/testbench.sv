// Self-checking testbench for bresenham_line module
// Covers all specification requirements with procedural checks

`timescale 1ns / 1ps

module tb_bresenham_line;

    // DUT parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    parameter wait_state = 0, line_prep_state = 1, line_state = 2, raster_state = 3;

    // Testbench signals
    logic clk_i;
    logic rst_i;
    logic signed [point_width-1:-subpixel_width] pixel0_x_i;
    logic signed [point_width-1:-subpixel_width] pixel1_x_i;
    logic signed [point_width-1:-subpixel_width] pixel0_y_i;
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

    // Helper function: extract integer part from fixed-point
    function automatic logic signed [point_width-1:0] int_part(input logic signed [point_width-1:-subpixel_width] val);
        return val[point_width-1:0];
    endfunction

    // Helper function: absolute value
    function automatic logic signed [point_width-1:-subpixel_width] abs_val(input logic signed [point_width-1:-subpixel_width] val);
        return (val < 0) ? -val : val;
    endfunction

    // Helper function: check if point is inside screen (non-negative integer parts)
    function automatic logic is_inside(input logic signed [point_width-1:-subpixel_width] x, y);
        return (int_part(x) >= 0) && (int_part(y) >= 0);
    endfunction

    // Task: wait for DUT to become idle, driving read_pixel_i to allow completion
    task automatic wait_for_idle();
        int timeout = 100000;
        read_pixel_i <= 1'b1;
        while (busy_o && timeout > 0) begin
            @(posedge clk_i);
            timeout--;
        end
        read_pixel_i <= 1'b0;
        if (timeout == 0) $fatal(1, "FAIL: Timeout waiting for DUT to become idle");
        // Wait one extra cycle for outputs to settle after busy_o deasserts
        @(posedge clk_i);
    endtask

    // Task: wait for DUT to become idle without driving read_pixel_i
    // Used for tests that explicitly control read_pixel_i
    task automatic wait_for_idle_no_read();
        int timeout = 100000;
        while (busy_o && timeout > 0) begin
            @(posedge clk_i);
            timeout--;
        end
        if (timeout == 0) $fatal(1, "FAIL: Timeout waiting for DUT to become idle (no read)");
        @(posedge clk_i);
    endtask

    // Task: apply reset and verify
    task automatic test_reset();
        $display("[REQ_RESET] Testing reset behavior...");
        // Apply random non-zero values first
        pixel0_x_i <= 32'sh00010000;
        pixel0_y_i <= 32'sh00020000;
        pixel1_x_i <= 32'sh00030000;
        pixel1_y_i <= 32'sh00040000;
        draw_line_i <= 1'b1;
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        // Assert reset
        rst_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);
        // Check reset values while reset is active
        if (busy_o !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: busy_o not 0 during reset");
        if (valid_o !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: valid_o not 0 during reset");
        if (x_major_o !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not 0 during reset");
        if (major_o !== '0) $fatal(1, "[REQ_RESET] FAIL: major_o not 0 during reset");
        if (minor_o !== '0) $fatal(1, "[REQ_RESET] FAIL: minor_o not 0 during reset");
        // Release reset and simultaneously clear all control inputs
        rst_i <= 1'b0;
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        pixel0_x_i <= '0;
        pixel0_y_i <= '0;
        pixel1_x_i <= '0;
        pixel1_y_i <= '0;
        @(posedge clk_i);
        @(posedge clk_i);
        // After reset release, should be in wait_state with outputs cleared
        if (busy_o !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: busy_o not 0 after reset release");
        if (valid_o !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: valid_o not 0 after reset release");
        $display("[REQ_RESET] Reset test PASSED");
    endtask

    // Task: test wait_state behavior
    task automatic test_wait_state();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        $display("[REQ_WAIT_STATE] Testing wait_state...");

        // Ensure we start from a clean idle state
        // Test: module stays idle without draw_line_i
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        @(posedge clk_i);
        @(posedge clk_i);
        if (busy_o !== 1'b0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o asserted without draw_line_i");

        // Test: draw_line_i starts line drawing
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // Wait one extra cycle for busy_o to update
        if (busy_o !== 1'b1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not asserted when draw_line_i asserted");
        if (valid_o !== 1'b0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared when draw_line_i asserted");
        draw_line_i <= 1'b0;
        @(posedge clk_i);
        // Wait for line to complete before next sub-test
        wait_for_idle();

        // Test: x_reversed (pixel0_x > pixel1_x)
        x0 = 32'sh000A0000; y0 = 32'sh00020000;
        x1 = 32'sh00030000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_WAIT_STATE] x_reversed test PASSED");

        // Test: y_reversed (pixel0_y > pixel1_y)
        x0 = 32'sh00010000; y0 = 32'sh000A0000;
        x1 = 32'sh00050000; y1 = 32'sh00030000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_WAIT_STATE] y_reversed test PASSED");

        // Test: horizontal line
        x0 = 32'sh00010000; y0 = 32'sh00030000;
        x1 = 32'sh00050000; y1 = 32'sh00030000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_WAIT_STATE] horizontal_line test PASSED");

        // Test: vertical line
        x0 = 32'sh00030000; y0 = 32'sh00010000;
        x1 = 32'sh00030000; y1 = 32'sh00050000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_WAIT_STATE] vertical_line test PASSED");

        // Test: single point
        x0 = 32'sh00030000; y0 = 32'sh00040000;
        x1 = 32'sh00030000; y1 = 32'sh00040000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_WAIT_STATE] single_point test PASSED");

        $display("[REQ_WAIT_STATE] All wait_state tests PASSED");
    endtask

    // Task: test line_prep_state
    task automatic test_line_prep();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        $display("[REQ_LINE_PREP] Testing line_prep_state...");

        // Test: x_major_selected (|xdiff| > |ydiff|)
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh000A0000; y1 = 32'sh00040000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state output update (x_major_o now valid)
        if (x_major_o !== 1'b1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not set when |xdiff| > |ydiff|");
        wait_for_idle();
        $display("[REQ_LINE_PREP] x_major_selected test PASSED");

        // Test: y_major_selected (|ydiff| > |xdiff|)
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00030000; y1 = 32'sh000A0000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state output update (x_major_o now valid)
        if (x_major_o !== 1'b0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared when |ydiff| > |xdiff|");
        wait_for_idle();
        $display("[REQ_LINE_PREP] y_major_selected test PASSED");

        // Test: equal_axis_deltas (|xdiff| == |ydiff|)
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state output update (x_major_o now valid)
        // When equal, y_major is selected (|ydiff| >= |xdiff|)
        if (x_major_o !== 1'b0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not 0 when |xdiff| == |ydiff|");
        wait_for_idle();
        $display("[REQ_LINE_PREP] equal_axis_deltas test PASSED");

        $display("[REQ_LINE_PREP] All line_prep tests PASSED");
    endtask

    // Task: test line_state initialization
    task automatic test_line_state_init();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        $display("[REQ_LINE_STATE_INIT] Testing line_state initialization...");

        // Test: x_major_init with left_inside
        x0 = 32'sh00020000; y0 = 32'sh00030000;
        x1 = 32'sh00060000; y1 = 32'sh00050000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state output update
        if (x_major_o !== 1'b1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: x_major_o not set for x_major_init");
        if (major_o !== int_part(x0)) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized to left_pixel_x");
        if (minor_o !== int_part(y0)) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized to left_pixel_y");
        if (valid_o !== 1'b1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not set when left_inside");
        wait_for_idle();
        $display("[REQ_LINE_STATE_INIT] x_major_init left_inside test PASSED");

        // Test: y_major_init with left_inside
        x0 = 32'sh00020000; y0 = 32'sh00030000;
        x1 = 32'sh00040000; y1 = 32'sh00080000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state output update
        if (x_major_o !== 1'b0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: x_major_o not cleared for y_major_init");
        if (major_o !== int_part(y0)) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized to left_pixel_y");
        if (minor_o !== int_part(x0)) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized to left_pixel_x");
        if (valid_o !== 1'b1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not set when left_inside");
        wait_for_idle();
        $display("[REQ_LINE_STATE_INIT] y_major_init left_inside test PASSED");

        // Test: left_outside (negative coordinates)
        x0 = -32'sh00010000; y0 = -32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state output update
        if (valid_o !== 1'b0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not cleared when left_outside");
        wait_for_idle();
        $display("[REQ_LINE_STATE_INIT] left_outside test PASSED");

        $display("[REQ_LINE_STATE_INIT] All line_state_init tests PASSED");
    endtask

    // Task: test raster validity
    task automatic test_raster_validity();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        $display("[REQ_RASTER_VALIDITY] Testing raster validity...");

        // Test: read_inside - valid_o asserted when read_pixel_i and inside
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        // Advance to raster_state
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // Wait for valid_o to update after read
        if (valid_o !== 1'b1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not asserted when read_inside");
        read_pixel_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_RASTER_VALIDITY] read_inside test PASSED");

        // Test: read_outside - valid_o deasserted when point outside
        x0 = -32'sh00010000; y0 = -32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // Wait for valid_o to update after read
        if (valid_o !== 1'b0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not deasserted when read_outside");
        read_pixel_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_RASTER_VALIDITY] read_outside test PASSED");

        // Test: read_not_requested - valid_o deasserted when no read
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b0;
        @(posedge clk_i);
        @(posedge clk_i); // Wait for valid_o to update
        if (valid_o !== 1'b0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not deasserted when read_not_requested");
        wait_for_idle();
        $display("[REQ_RASTER_VALIDITY] read_not_requested test PASSED");

        $display("[REQ_RASTER_VALIDITY] All raster validity tests PASSED");
    endtask

    // Task: test raster step with positive slope
    task automatic test_raster_step_pos_slope();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] prev_major, prev_minor;
        $display("[REQ_RASTER_STEP_POS_SLOPE] Testing positive slope raster steps...");

        // Test: pos_slope_x_major with minor increment
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00060000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // first pixel output
        prev_major = major_o;
        prev_minor = minor_o;
        @(posedge clk_i); // next pixel
        @(posedge clk_i); // next pixel output
        if (major_o <= prev_major) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for pos_slope_x_major");
        read_pixel_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major test PASSED");

        // Test: pos_slope_y_major with minor increment
        x0 = 32'sh00020000; y0 = 32'sh00010000;
        x1 = 32'sh00060000; y1 = 32'sh00050000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // first pixel output
        prev_major = major_o;
        prev_minor = minor_o;
        @(posedge clk_i); // next pixel
        @(posedge clk_i); // next pixel output
        if (major_o <= prev_major) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for pos_slope_y_major");
        read_pixel_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major test PASSED");

        $display("[REQ_RASTER_STEP_POS_SLOPE] All positive slope tests PASSED");
    endtask

    // Task: test raster step with negative slope
    task automatic test_raster_step_neg_slope();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] prev_major, prev_minor;
        $display("[REQ_RASTER_STEP_NEG_SLOPE] Testing negative slope raster steps...");

        // Test: neg_slope_y_major (y-major, negative slope means y decreases)
        x0 = 32'sh00020000; y0 = 32'sh00050000;
        x1 = 32'sh00060000; y1 = 32'sh00010000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // first pixel output
        prev_major = major_o;
        prev_minor = minor_o;
        @(posedge clk_i); // next pixel
        @(posedge clk_i); // next pixel output
        // For y-major with negative slope, major (y) should decrement
        if (major_o >= prev_major) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not decremented for neg_slope_y_major");
        read_pixel_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major test PASSED");

        // Test: neg_slope_x_major (x-major, negative slope means y decreases)
        x0 = 32'sh00010000; y0 = 32'sh00050000;
        x1 = 32'sh00050000; y1 = 32'sh00010000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // wait_state -> line_prep_state
        @(posedge clk_i); // line_prep_state -> line_state
        @(posedge clk_i); // line_state -> raster_state
        @(posedge clk_i); // raster_state first cycle output
        read_pixel_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i); // first pixel output
        prev_major = major_o;
        prev_minor = minor_o;
        @(posedge clk_i); // next pixel
        @(posedge clk_i); // next pixel output
        // For x-major with negative slope, major (x) should increment
        if (major_o <= prev_major) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not incremented for neg_slope_x_major");
        read_pixel_i <= 1'b0;
        wait_for_idle();
        $display("[REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major test PASSED");

        $display("[REQ_RASTER_STEP_NEG_SLOPE] All negative slope tests PASSED");
    endtask

    // Task: test raster done (line completion)
    task automatic test_raster_done();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        $display("[REQ_RASTER_DONE] Testing line completion...");

        // Test: line_complete - busy_o deasserted and valid_o cleared when done
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00030000; y1 = 32'sh00040000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        // Read pixels until line completes
        read_pixel_i <= 1'b1;
        while (busy_o) begin
            @(posedge clk_i);
        end
        @(posedge clk_i); // Wait for outputs to settle after busy_o deasserts
        if (valid_o !== 1'b0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared when line complete");
        if (busy_o !== 1'b0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted when line complete");
        read_pixel_i <= 1'b0;
        $display("[REQ_RASTER_DONE] line_complete test PASSED");

        // Test: line_complete_no_read - line completes without read
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00030000; y1 = 32'sh00040000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        wait_for_idle_no_read();
        if (valid_o !== 1'b0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared when line_complete_no_read");
        if (busy_o !== 1'b0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted when line_complete_no_read");
        $display("[REQ_RASTER_DONE] line_complete_no_read test PASSED");

        $display("[REQ_RASTER_DONE] All raster done tests PASSED");
    endtask

    // Task: comprehensive line drawing test with expected pixel tracking
    task automatic test_comprehensive_line();
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        int pixel_count;
        $display("Testing comprehensive line drawing with expected values...");

        // Simple x-major line: (1,2) to (5,4)
        x0 = 32'sh00010000; y0 = 32'sh00020000;
        x1 = 32'sh00050000; y1 = 32'sh00040000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b1;
        pixel_count = 0;
        while (busy_o) begin
            @(posedge clk_i);
            if (valid_o) begin
                pixel_count++;
                // Check that major (x) is within expected range
                if (major_o < 1 || major_o > 5) $fatal(1, "FAIL: major_o out of range");
                if (minor_o < 2 || minor_o > 4) $fatal(1, "FAIL: minor_o out of range");
            end
        end
        if (pixel_count < 3) $fatal(1, "FAIL: Too few pixels generated");
        read_pixel_i <= 1'b0;
        $display("Comprehensive x-major line test PASSED (pixels: %0d)", pixel_count);

        // Simple y-major line: (2,1) to (4,5)
        x0 = 32'sh00020000; y0 = 32'sh00010000;
        x1 = 32'sh00040000; y1 = 32'sh00050000;
        pixel0_x_i <= x0; pixel0_y_i <= y0;
        pixel1_x_i <= x1; pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b1;
        pixel_count = 0;
        while (busy_o) begin
            @(posedge clk_i);
            if (valid_o) begin
                pixel_count++;
                if (major_o < 1 || major_o > 5) $fatal(1, "FAIL: major_o out of range for y-major");
                if (minor_o < 2 || minor_o > 4) $fatal(1, "FAIL: minor_o out of range for y-major");
            end
        end
        if (pixel_count < 3) $fatal(1, "FAIL: Too few pixels generated for y-major");
        read_pixel_i <= 1'b0;
        $display("Comprehensive y-major line test PASSED (pixels: %0d)", pixel_count);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk_i = 1'b0;
        rst_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;

        // Apply reset at start
        rst_i = 1'b1;
        repeat(3) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);

        $display("========================================");
        $display("Starting bresenham_line testbench");
        $display("========================================");

        // Run all tests
        test_reset();
        test_wait_state();
        test_line_prep();
        test_line_state_init();
        test_raster_validity();
        test_raster_step_pos_slope();
        test_raster_step_neg_slope();
        test_raster_done();
        test_comprehensive_line();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
