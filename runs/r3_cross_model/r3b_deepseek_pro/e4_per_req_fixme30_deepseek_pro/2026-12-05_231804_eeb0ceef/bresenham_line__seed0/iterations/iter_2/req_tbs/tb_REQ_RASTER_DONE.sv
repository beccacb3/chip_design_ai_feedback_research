module tb_REQ_RASTER_DONE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam SUBWIDTH = SUBPIXEL_WIDTH;

    // Clock and reset
    reg clk;
    reg rst;

    // DUT inputs
    reg signed [POINT_WIDTH-1:-SUBWIDTH] pixel0_x_i;
    reg signed [POINT_WIDTH-1:-SUBWIDTH] pixel1_x_i;
    reg signed [POINT_WIDTH-1:-SUBWIDTH] pixel0_y_i;
    reg signed [POINT_WIDTH-1:-SUBWIDTH] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;

    // DUT outputs
    wire busy_o;
    wire valid_o;
    wire signed [POINT_WIDTH-1:0] major_o;
    wire signed [POINT_WIDTH-1:0] minor_o;
    wire x_major_o;

    // Instantiate DUT
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBPIXEL_WIDTH)
    ) dut (
        .clk_i(clk),
        .rst_i(rst),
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
    always #5 clk = ~clk;

    // Timeout counter for safety
    integer timeout_counter;

    // Task to apply reset
    task automatic apply_reset;
        rst = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to start a line drawing
    task automatic start_line(input signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1);
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk);
        draw_line_i = 0;
    endtask

    // Task to read a pixel (pulse read_pixel_i)
    task automatic read_pixel;
        read_pixel_i = 1;
        @(posedge clk);
        read_pixel_i = 0;
        @(posedge clk);
    endtask

    // Task to wait until busy_o is asserted with timeout
    task automatic wait_busy;
        timeout_counter = 0;
        while (!busy_o && timeout_counter < 1000) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= 1000) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for busy_o assertion");
        end
    endtask

    // Task to wait until busy_o is deasserted with timeout
    task automatic wait_not_busy;
        timeout_counter = 0;
        while (busy_o && timeout_counter < 1000) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= 1000) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for busy_o deassertion");
        end
    endtask

    // Task to wait until valid_o is asserted with timeout
    task automatic wait_valid;
        timeout_counter = 0;
        while (!valid_o && busy_o && timeout_counter < 1000) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= 1000) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for valid_o assertion");
        end
    endtask

    // ------------------------------------------------------------
    // Test: line_complete
    // Description: In raster_state, when the major coordinate has
    // reached its goal and the module is busy, the module must
    // deassert busy_o and clear valid_o, indicating the line
    // drawing is complete. The FSM then transitions back to
    // wait_state.
    //
    // This test reads all pixels including the last one, then
    // verifies that busy_o and valid_o are deasserted.
    // ------------------------------------------------------------
    task automatic test_line_complete;
        integer pixel_count;
        reg signed [POINT_WIDTH-1:0] expected_major_goal;
        reg last_pixel_seen;
        reg done;

        $display("Running test_line_complete...");

        apply_reset();

        // Use a simple horizontal line: (0,0) to (5,0)
        // Major axis is X, goal = 5
        start_line(0, 0, 5, 0);

        // Wait for busy to be asserted
        wait_busy();

        // Verify x_major_o is set correctly for horizontal line
        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: Expected x_major_o=1 for horizontal line");
        end

        // Read all pixels until line completes
        pixel_count = 0;
        last_pixel_seen = 0;
        expected_major_goal = 5;
        done = 0;

        while (busy_o && !done) begin
            wait_valid();

            // If busy dropped while waiting, line is done
            if (!busy_o) begin
                if (valid_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o should be 0 when busy_o deasserts");
                end
                done = 1;
            end else begin
                // Check that we have a valid pixel
                if (valid_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o not asserted while busy");
                end

                // Track if this is the last pixel
                if (major_o == expected_major_goal) begin
                    last_pixel_seen = 1;
                end

                // Read the pixel to advance
                read_pixel();
                pixel_count = pixel_count + 1;

                // After reading the last pixel, busy should deassert on next cycle
                if (last_pixel_seen) begin
                    @(posedge clk);
                    if (busy_o !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: busy_o not deasserted after reading last pixel");
                    end
                    if (valid_o !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o not deasserted after reading last pixel");
                    end
                    done = 1;
                end
            end
        end

        // Verify we processed the correct number of pixels (0 through 5 = 6 pixels)
        if (pixel_count != 6) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: Expected 6 pixels, got %0d", pixel_count);
        end

        // After busy deasserted, verify FSM is in wait_state by starting a new line
        start_line(0, 0, 3, 3);
        wait_busy();
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: FSM did not transition to wait_state, cannot start new line");
        end

        // Clean up: wait for this line to complete
        wait_not_busy();

        $display("line_complete: PASSED");
    endtask

    // ------------------------------------------------------------
    // Test: line_complete_no_read
    // Description: In raster_state, when the major coordinate has
    // reached its goal and the module is busy, but read_pixel_i
    // is not asserted for the final pixel, the module must still
    // deassert busy_o and clear valid_o, indicating the line
    // drawing is complete. The FSM then transitions back to
    // wait_state.
    //
    // This test reads all pixels EXCEPT the last one, then
    // verifies that busy_o and valid_o eventually deassert
    // without requiring read_pixel_i.
    // ------------------------------------------------------------
    task automatic test_line_complete_no_read;
        integer pixel_count;
        reg signed [POINT_WIDTH-1:0] expected_major_goal;
        reg last_pixel_seen;
        reg done;

        $display("Running test_line_complete_no_read...");

        apply_reset();

        // Use a simple vertical line: (0,0) to (0,4)
        // Major axis is Y, goal = 4
        start_line(0, 0, 0, 4);

        // Wait for busy to be asserted
        wait_busy();

        // Verify x_major_o is set correctly for vertical line
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: Expected x_major_o=0 for vertical line");
        end

        // Read all pixels except the last one
        pixel_count = 0;
        last_pixel_seen = 0;
        expected_major_goal = 4;
        done = 0;

        while (busy_o && !done) begin
            wait_valid();

            // If busy dropped while waiting, line is done
            if (!busy_o) begin
                if (valid_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o should be 0 when busy_o deasserts");
                end
                done = 1;
            end else begin
                // Check that we have a valid pixel
                if (valid_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o not asserted while busy");
                end

                // Check if this is the last pixel
                if (major_o == expected_major_goal) begin
                    last_pixel_seen = 1;
                    // Do NOT read this pixel - we want to test completion without read
                    // Wait for busy to deassert on its own
                    timeout_counter = 0;
                    while (busy_o && timeout_counter < 100) begin
                        @(posedge clk);
                        timeout_counter = timeout_counter + 1;
                    end
                    if (timeout_counter >= 100) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: Timeout waiting for busy_o to deassert without reading last pixel");
                    end
                    if (busy_o !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: busy_o not deasserted after reaching goal without read");
                    end
                    if (valid_o !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o not deasserted after reaching goal without read");
                    end
                    done = 1;
                end else begin
                    // Read the pixel to advance
                    read_pixel();
                    pixel_count = pixel_count + 1;
                end
            end
        end

        // Verify we processed the correct number of pixels (0 through 3 = 4 pixels read, last not read)
        if (pixel_count != 4) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: Expected 4 pixels read, got %0d", pixel_count);
        end

        // After busy deasserted, verify FSM is in wait_state by starting a new line
        start_line(0, 0, 2, 2);
        wait_busy();
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: FSM did not transition to wait_state, cannot start new line");
        end

        // Clean up: wait for this line to complete
        wait_not_busy();

        $display("line_complete_no_read: PASSED");
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        clk = 0;
        rst = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        timeout_counter = 0;

        // Apply reset at start
        apply_reset();

        // Run tests
        test_line_complete();
        test_line_complete_no_read();

        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end

endmodule
