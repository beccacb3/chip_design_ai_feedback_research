module tb_REQ_RASTER_VALIDITY;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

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
        @(negedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);
        @(negedge clk_i);
    endtask

    // Task to initiate a line drawing
    task automatic start_line(
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        @(negedge clk_i);
        draw_line_i = 1'b0;
    endtask

    // Task to wait until DUT enters raster_state and first output is ready.
    // The FSM sequence: wait_state -> line_prep_state -> line_state -> raster_state.
    // After draw_line_i is sampled, busy_o asserts. Then it takes 2 more cycles
    // (line_prep_state, line_state) to enter raster_state. In raster_state,
    // the first valid_o may appear on the same cycle or one cycle later
    // depending on internal pipeline. We wait for busy_o assertion, then
    // wait additional cycles until we see valid_o or until a timeout.
    task automatic wait_until_raster_state;
        integer timeout;
        // Wait for busy_o to be asserted
        timeout = 0;
        while (busy_o !== 1'b1 && timeout < 100) begin
            @(posedge clk_i);
            timeout = timeout + 1;
        end
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Timeout waiting for busy_o assertion");
        end
        // Wait for the FSM to reach raster_state and produce first output.
        // We wait up to 10 cycles for valid_o to assert (or for busy_o to stay high
        // indicating we are in raster_state). We sample at negedge to avoid races.
        timeout = 0;
        while (timeout < 10) begin
            @(negedge clk_i);
            // If we see valid_o or busy_o is high and we've waited enough cycles
            // (at least 2 for line_prep_state + line_state), we are in raster_state.
            if (timeout >= 2) begin
                // We are in raster_state
                break;
            end
            timeout = timeout + 1;
        end
        if (timeout >= 10) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Timeout waiting for raster_state");
        end
    endtask

    // Task to apply a read pulse and check valid_o on the next negedge
    task automatic do_read_and_check(
        input logic expected_valid,
        input string scenario
    );
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        @(negedge clk_i);
        read_pixel_i = 1'b0;
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario %s: valid_o = %b, expected %b",
                   scenario, valid_o, expected_valid);
        end
    endtask

    // Task to check valid_o without asserting read
    task automatic check_valid_without_read(
        input logic expected_valid,
        input string scenario
    );
        @(negedge clk_i);
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario %s: valid_o = %b, expected %b",
                   scenario, valid_o, expected_valid);
        end
    endtask

    // Task to wait for line completion (busy_o deasserted)
    task automatic wait_for_completion;
        integer timeout;
        timeout = 0;
        while (busy_o !== 1'b0 && timeout < 1000) begin
            @(posedge clk_i);
            timeout = timeout + 1;
        end
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Timeout waiting for line completion");
        end
        @(negedge clk_i);
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        // =============================================
        // Test 1: read_inside - read when point is inside screen
        // =============================================
        $display("Test 1: read_inside");
        // Draw a short horizontal line from (0,0) to (3,0) - all points inside
        start_line(16'sd0, 16'sd0, 16'sd3, 16'sd0);
        wait_until_raster_state();
        // First point should be valid (inside, read requested)
        do_read_and_check(1'b1, "read_inside_first");
        // Read next points
        repeat(3) begin
            do_read_and_check(1'b1, "read_inside_subsequent");
        end
        wait_for_completion();

        // =============================================
        // Test 2: read_outside - read when point is outside screen
        // =============================================
        $display("Test 2: read_outside");
        // Draw a line with negative coordinates to get outside points
        // Start at (-5, -5) to (0, 0) - first points are outside
        start_line(-16'sd5, -16'sd5, 16'sd0, 16'sd0);
        wait_until_raster_state();
        // First point should be outside, valid_o should be 0 even with read
        do_read_and_check(1'b0, "read_outside_first");
        // Read more outside points
        repeat(4) begin
            do_read_and_check(1'b0, "read_outside_subsequent");
        end
        // Eventually we should get inside points - read until valid
        // Use a counter to avoid infinite loop
        begin
            integer read_count;
            logic found_valid;
            found_valid = 1'b0;
            for (read_count = 0; read_count < 10; read_count = read_count + 1) begin
                do_read_and_check(1'b1, "read_outside_eventually_inside");
                if (valid_o === 1'b1) begin
                    found_valid = 1'b1;
                    read_count = 10; // exit loop by setting counter to limit
                end
            end
            if (!found_valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_outside: never got valid inside point");
            end
        end
        wait_for_completion();

        // =============================================
        // Test 3: prev_outside - previous point was outside, current inside
        // =============================================
        $display("Test 3: prev_outside");
        // Draw line from (-1, 0) to (2, 0) - first point outside, then inside
        start_line(-16'sd1, 16'sd0, 16'sd2, 16'sd0);
        wait_until_raster_state();
        // First point is outside, read it
        do_read_and_check(1'b0, "prev_outside_first_outside");
        // Now the next point should be inside, and because previous was outside,
        // valid_o should be 1 even without read
        // Spec: valid_o = is_inside && (read_requested || previously_outside)
        check_valid_without_read(1'b1, "prev_outside_current_inside_no_read");
        // Now read to advance
        do_read_and_check(1'b1, "prev_outside_read_inside");
        // Continue reading remaining points
        repeat(2) begin
            do_read_and_check(1'b1, "prev_outside_remaining");
        end
        wait_for_completion();

        // =============================================
        // Test 4: prev_inside - previous point was inside, current inside, no read
        // =============================================
        $display("Test 4: prev_inside");
        // Draw line from (0, 0) to (3, 0) - all inside
        start_line(16'sd0, 16'sd0, 16'sd3, 16'sd0);
        wait_until_raster_state();
        // First point: read to get it
        do_read_and_check(1'b1, "prev_inside_first_read");
        // Now previous was inside, current is inside, but no read requested
        // valid_o should be 0 because no read and previous was inside
        check_valid_without_read(1'b0, "prev_inside_no_read");
        // Now read to advance
        do_read_and_check(1'b1, "prev_inside_read");
        // Continue
        repeat(2) begin
            do_read_and_check(1'b1, "prev_inside_remaining");
        end
        wait_for_completion();

        // =============================================
        // Test 5: read_not_requested - inside point but no read
        // =============================================
        $display("Test 5: read_not_requested");
        // Draw line from (0, 0) to (2, 0)
        start_line(16'sd0, 16'sd0, 16'sd2, 16'sd0);
        wait_until_raster_state();
        // For the first point, previously_outside_screen initial value determines behavior.
        // The spec does not specify the reset value of previously_outside_screen.
        // We check valid_o without read and determine the initial value.
        // If previously_outside_screen initializes to 1, valid_o should be 1 (auto-valid).
        // If it initializes to 0, valid_o should be 0 (needs read).
        @(negedge clk_i);
        if (valid_o === 1'b1) begin
            // previously_outside_screen initialized to 1 - first point auto-valid
            $display("Note: First point auto-valid (previously_outside_screen initialized to 1)");
            // Read to consume it and advance
            do_read_and_check(1'b1, "read_not_requested_consume_first");
        end else if (valid_o === 1'b0) begin
            // previously_outside_screen initialized to 0 - need read for first point
            $display("Note: First point needs read (previously_outside_screen initialized to 0)");
            do_read_and_check(1'b1, "read_not_requested_first_read");
        end else begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_not_requested: valid_o = %b (expected 0 or 1)", valid_o);
        end
        // Now previous was inside, no read -> valid_o should be 0
        check_valid_without_read(1'b0, "read_not_requested_no_read_inside");
        // Read to advance
        do_read_and_check(1'b1, "read_not_requested_read");
        wait_for_completion();

        // =============================================
        // Test 6: previously_outside_screen flag update verification
        // =============================================
        $display("Test 6: previously_outside_screen update");
        // Draw line from (-2, 0) to (1, 0) - first two outside, then inside
        start_line(-16'sd2, 16'sd0, 16'sd1, 16'sd0);
        wait_until_raster_state();
        // First point outside, read
        do_read_and_check(1'b0, "flag_update_first_outside");
        // Second point outside, read
        do_read_and_check(1'b0, "flag_update_second_outside");
        // Third point inside, previous was outside -> should be valid without read
        check_valid_without_read(1'b1, "flag_update_inside_after_outside");
        // Read to consume
        do_read_and_check(1'b1, "flag_update_read_inside");
        // Fourth point inside, previous was inside -> no read -> valid_o = 0
        check_valid_without_read(1'b0, "flag_update_inside_after_inside_no_read");
        // Read to finish
        do_read_and_check(1'b1, "flag_update_final_read");
        wait_for_completion();

        // =============================================
        // Test 7: Edge case - line with all points outside
        // =============================================
        $display("Test 7: all points outside");
        start_line(-16'sd5, -16'sd5, -16'sd2, -16'sd2);
        wait_until_raster_state();
        // All points outside, valid_o should always be 0
        repeat(5) begin
            do_read_and_check(1'b0, "all_outside");
        end
        wait_for_completion();

        // =============================================
        // Test 8: Edge case - single point line (start == end)
        // =============================================
        $display("Test 8: single point line");
        start_line(16'sd0, 16'sd0, 16'sd0, 16'sd0);
        wait_until_raster_state();
        // Single point, should be valid on read
        do_read_and_check(1'b1, "single_point");
        wait_for_completion();

        // =============================================
        // Test 9: Vertical line (y-major) to test x_major_o = 0 case
        // =============================================
        $display("Test 9: vertical line (y-major)");
        start_line(16'sd0, 16'sd0, 16'sd0, 16'sd3);
        wait_until_raster_state();
        // Check x_major_o is 0
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Vertical line: x_major_o = %b, expected 0", x_major_o);
        end
        // Read points
        repeat(4) begin
            do_read_and_check(1'b1, "vertical_line");
        end
        wait_for_completion();

        // =============================================
        // Test 10: Test valid_o deassertion after line completion
        // =============================================
        $display("Test 10: valid_o after line completion");
        start_line(16'sd0, 16'sd0, 16'sd1, 16'sd0);
        wait_until_raster_state();
        // Read all points
        do_read_and_check(1'b1, "completion_first");
        do_read_and_check(1'b1, "completion_second");
        // After last point, DUT should go to wait_state, valid_o should be 0
        @(posedge clk_i);
        @(negedge clk_i);
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] After completion: valid_o = %b, expected 0", valid_o);
        end
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] After completion: busy_o = %b, expected 0", busy_o);
        end

        $display("PASS: [REQ_RASTER_VALIDITY]");
        $finish;
    end

endmodule
