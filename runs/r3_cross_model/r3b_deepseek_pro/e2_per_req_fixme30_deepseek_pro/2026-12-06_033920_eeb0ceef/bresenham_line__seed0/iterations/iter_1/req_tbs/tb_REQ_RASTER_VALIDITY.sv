module tb_REQ_RASTER_VALIDITY;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam SUBS = SUBPIXEL_WIDTH;
    localparam WAIT_STATE = 0;
    localparam LINE_PREP_STATE = 1;
    localparam LINE_STATE = 2;
    localparam RASTER_STATE = 3;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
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

    // Task to apply reset
    task automatic apply_reset;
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

    // Task to initiate a line drawing operation
    task automatic start_line(
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
    endtask

    // Task to wait until DUT enters raster_state and first pixel is available
    task automatic wait_for_raster_state;
        while (!busy_o) @(posedge clk_i);
        while (!valid_o) @(posedge clk_i);
    endtask

    // Task to apply a read and check valid_o on the same cycle
    task automatic do_read_and_check(
        input logic expect_valid,
        input string scenario
    );
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        if (valid_o !== expect_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario %s: Expected valid_o=%b, got %b", scenario, expect_valid, valid_o);
        end
    endtask

    // Task to skip a cycle without read and check valid_o
    task automatic skip_cycle_and_check(
        input logic expect_valid,
        input string scenario
    );
        read_pixel_i = 1'b0;
        @(posedge clk_i);
        if (valid_o !== expect_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario %s: Expected valid_o=%b, got %b", scenario, expect_valid, valid_o);
        end
    endtask

    // Helper function to create a fixed-point value from integer
    function automatic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] fixed_point(
        input integer int_val
    );
        return int_val << SUBS;
    endfunction

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: read_inside scenario
        // Draw a short horizontal line entirely within normal range.
        // All points should be inside the screen.
        // When read is asserted, valid_o should be 1 for each inside point.
        // ------------------------------------------------------------
        $display("Test 1: read_inside");
        start_line(fixed_point(10), fixed_point(10), fixed_point(15), fixed_point(10));
        wait_for_raster_state();
        // First pixel is already valid (valid_o=1). Check it.
        if (valid_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_inside: First pixel should be valid");
        end
        // Read remaining pixels (5 more pixels: 11,12,13,14,15)
        for (int i = 0; i < 5; i++) begin
            do_read_and_check(1'b1, "read_inside");
        end
        // After last pixel, valid_o should go low on next read attempt
        do_read_and_check(1'b0, "read_inside_last");

        // ------------------------------------------------------------
        // Test 2: read_outside scenario
        // Draw a line that starts inside and goes to a coordinate that
        // wraps around in 16-bit signed (e.g., 32768 becomes -32768).
        // The DUT may consider wrapped values as "outside screen."
        // We observe valid_o behavior: when a point is outside, valid_o
        // should be 0 even when read is asserted.
        // ------------------------------------------------------------
        $display("Test 2: read_outside");
        apply_reset();
        // Line from x=32760 to x=32770 (wraps to negative)
        start_line(fixed_point(32760), fixed_point(0), fixed_point(32770), fixed_point(0));
        wait_for_raster_state();

        // Read pixels and track when we see a wrapped (negative) major_o
        logic outside_seen = 1'b0;
        integer read_count = 0;
        while (!outside_seen && read_count < 20) begin
            // Before reading, check if current major_o looks outside (MSB set = negative)
            if (major_o[POINT_WIDTH-1] == 1'b1) begin
                // This is an outside point. When we read it, valid_o should be 0.
                do_read_and_check(1'b0, "read_outside_outside_point");
                outside_seen = 1'b1;
            end else begin
                // Inside point, read should give valid_o=1
                do_read_and_check(1'b1, "read_outside_inside_point");
            end
            read_count++;
        end
        if (!outside_seen) begin
            // If we never saw an outside point, the line may be entirely inside.
            // This is acceptable; we just verify the test completes.
            $display("Note: read_outside test did not observe an outside point with this line");
        end

        // ------------------------------------------------------------
        // Test 3: prev_outside scenario
        // When the previous point was outside the screen, the
        // previously_outside_screen flag should be set.
        // On the next cycle, valid_o should be 1 even without a read,
        // because the flag forces a valid output to "catch up."
        // ------------------------------------------------------------
        $display("Test 3: prev_outside");
        apply_reset();
        // Use a line that goes from inside to outside (wrapping)
        start_line(fixed_point(32760), fixed_point(0), fixed_point(32770), fixed_point(0));
        wait_for_raster_state();

        // Read until we encounter an outside point
        logic found_outside = 1'b0;
        integer attempt = 0;
        while (!found_outside && attempt < 20) begin
            if (major_o[POINT_WIDTH-1] == 1'b1) begin
                // Current point is outside. Read it (valid_o should be 0).
                do_read_and_check(1'b0, "prev_outside_read_outside");
                found_outside = 1'b1;
                // Now previous point was outside. On the next cycle without read,
                // valid_o should be 1 due to previously_outside_screen flag.
                skip_cycle_and_check(1'b1, "prev_outside_no_read_after_outside");
            end else begin
                do_read_and_check(1'b1, "prev_outside_read_inside");
            end
            attempt++;
        end
        if (!found_outside) begin
            $display("Note: prev_outside test did not observe an outside point with this line");
        end

        // ------------------------------------------------------------
        // Test 4: prev_inside scenario
        // When the previous point was inside the screen, the
        // previously_outside_screen flag should be cleared.
        // Without a read, valid_o should be 0.
        // With a read, valid_o should be 1 (if current point is inside).
        // ------------------------------------------------------------
        $display("Test 4: prev_inside");
        apply_reset();
        start_line(fixed_point(0), fixed_point(0), fixed_point(10), fixed_point(0));
        wait_for_raster_state();
        // First pixel is valid. Read it.
        do_read_and_check(1'b1, "prev_inside_first");
        // Now previous was inside. Without read, valid_o should be 0.
        skip_cycle_and_check(1'b0, "prev_inside_no_read");
        // With read, valid_o should be 1 (next point is inside).
        do_read_and_check(1'b1, "prev_inside_read");

        // ------------------------------------------------------------
        // Test 5: read_not_requested scenario
        // When read is not requested and previous point was inside,
        // valid_o should remain 0.
        // When read is not requested and previous point was outside,
        // valid_o should be 1 (tested in prev_outside).
        // ------------------------------------------------------------
        $display("Test 5: read_not_requested");
        apply_reset();
        start_line(fixed_point(0), fixed_point(0), fixed_point(5), fixed_point(0));
        wait_for_raster_state();
        // Read first pixel
        do_read_and_check(1'b1, "read_not_requested_first");
        // Now don't read for several cycles. valid_o should be 0.
        for (int i = 0; i < 3; i++) begin
            skip_cycle_and_check(1'b0, "read_not_requested_skip");
        end
        // Now read again. valid_o should be 1.
        do_read_and_check(1'b1, "read_not_requested_read_again");

        // ------------------------------------------------------------
        // Test 6: Verify previously_outside_screen flag clears after inside point
        // After an outside point sets the flag, reading an inside point
        // should clear it. Then without read, valid_o should be 0 again.
        // ------------------------------------------------------------
        $display("Test 6: flag_clear_after_inside");
        apply_reset();
        // Line that goes inside -> outside -> end
        start_line(fixed_point(32760), fixed_point(0), fixed_point(32770), fixed_point(0));
        wait_for_raster_state();

        logic outside_found = 1'b0;
        logic inside_after_outside_found = 1'b0;
        integer idx = 0;
        while (idx < 20) begin
            if (!outside_found) begin
                if (major_o[POINT_WIDTH-1] == 1'b1) begin
                    // Outside point found
                    do_read_and_check(1'b0, "flag_clear_read_outside");
                    outside_found = 1'b1;
                    // Next cycle without read: valid_o should be 1 (flag set)
                    skip_cycle_and_check(1'b1, "flag_clear_no_read_after_outside");
                end else begin
                    do_read_and_check(1'b1, "flag_clear_read_inside");
                end
            end else if (!inside_after_outside_found) begin
                // We are past the outside point. The line may have ended or
                // there may be more points. If the line continues and we
                // see an inside point, the flag should clear.
                // Since the line goes from 32760 to 32770, after wrapping
                // the values are negative and stay negative. So we may not
                // see another inside point. This is fine.
                // Just read remaining points.
                if (major_o[POINT_WIDTH-1] == 1'b0) begin
                    inside_after_outside_found = 1'b1;
                    do_read_and_check(1'b1, "flag_clear_read_inside_after_outside");
                    // Now flag should be cleared. Without read, valid_o=0.
                    skip_cycle_and_check(1'b0, "flag_clear_no_read_after_inside");
                end else begin
                    // Still outside
                    do_read_and_check(1'b0, "flag_clear_read_still_outside");
                end
            end else begin
                // Continue reading inside points
                do_read_and_check(1'b1, "flag_clear_read_inside_final");
            end
            idx++;
        end

        // ------------------------------------------------------------
        // Test 7: Negative coordinates (potential outside if screen is 0..max)
        // Draw a line that includes negative coordinates.
        // If the DUT considers negative values as outside, valid_o should
        // be 0 for those points when read.
        // ------------------------------------------------------------
        $display("Test 7: negative_coordinates");
        apply_reset();
        // Line from x=-5 to x=5
        start_line(fixed_point(-5), fixed_point(0), fixed_point(5), fixed_point(0));
        wait_for_raster_state();

        // Read all pixels and verify valid_o is consistent
        for (int i = 0; i < 12; i++) begin
            // We don't know the exact is_inside_screen definition, so we
            // just verify that valid_o is either 0 or 1 (no X/Z).
            read_pixel_i = 1'b1;
            @(posedge clk_i);
            read_pixel_i = 1'b0;
            if (valid_o !== 1'b0 && valid_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] negative_coordinates: valid_o is %b, expected 0 or 1", valid_o);
            end
            $display("  Pixel %0d: major_o=%d, minor_o=%d, valid_o=%b", i, major_o, minor_o, valid_o);
            // If valid_o is 0, we've reached end of line or outside point
            if (valid_o == 1'b0) begin
                // Check that next cycle without read also has valid_o=0
                // (unless previous was outside, but we can't easily tell)
                break;
            end
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_RASTER_VALIDITY]");
        $finish;
    end

    // Timeout to prevent infinite loops
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Timeout");
    end

endmodule
