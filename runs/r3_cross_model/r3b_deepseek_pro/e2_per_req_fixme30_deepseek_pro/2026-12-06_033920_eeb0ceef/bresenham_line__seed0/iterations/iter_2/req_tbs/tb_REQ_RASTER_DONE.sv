module tb_REQ_RASTER_DONE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam WAIT_STATE = 0;
    localparam LINE_PREP_STATE = 1;
    localparam LINE_STATE = 2;
    localparam RASTER_STATE = 3;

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

    // Helper localparam for the subpixel width index
    localparam SUBWIDTH = SUBPIXEL_WIDTH;

    // Instantiate DUT
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBWIDTH)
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

    // Task to apply reset
    task apply_reset();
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

    // Task to start a line drawing operation
    task start_line(input signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1);
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk);
        draw_line_i = 0;
        @(posedge clk); // DUT samples draw_line_i, moves to line_prep_state
    endtask

    // Task to read a pixel (pulse read_pixel_i)
    task read_pixel();
        read_pixel_i = 1;
        @(posedge clk);
        read_pixel_i = 0;
        @(posedge clk);
    endtask

    // Task to wait until busy_o is deasserted
    task wait_not_busy();
        while (busy_o) begin
            @(posedge clk);
        end
    endtask

    // Task to drain all remaining valid pixels by reading them
    task drain_line();
        while (busy_o) begin
            read_pixel();
        end
    endtask

    // Test: line_complete
    // Description: In raster_state, when the major coordinate has reached its goal
    // and the module is busy, the module must deassert busy_o and clear valid_o,
    // indicating the line drawing is complete. The FSM then transitions back to wait_state.
    // This test reads all pixels until the line is naturally completed.
    task test_line_complete();
        integer pixel_count;
        begin
            $display("Running test_line_complete...");
            apply_reset();

            // Draw a short horizontal line: (0,0) to (3,0)
            // Major axis is X, delta_major = 3, delta_minor = 0
            start_line(16'sd0, 16'sd0, 16'sd3, 16'sd0);

            // Wait for busy to be asserted
            while (!busy_o) @(posedge clk);

            // Read pixels until busy deasserts.
            pixel_count = 0;
            while (busy_o) begin
                read_pixel();
                pixel_count++;
                if (pixel_count > 100) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: Timeout waiting for busy to deassert");
                end
            end

            // After busy deasserts, check that valid_o is low
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o not low after busy deasserted");
            end

            // Check that we are back in wait_state (by starting a new line without reset)
            // If FSM is in wait_state, a new draw_line_i should be accepted.
            start_line(16'sd0, 16'sd0, 16'sd2, 16'sd0);
            @(posedge clk);
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: DUT did not accept new draw_line_i after completion");
            end

            // Drain the second line
            drain_line();
            wait_not_busy();

            $display("test_line_complete PASSED");
        end
    endtask

    // Test: line_complete_no_read
    // Description: In raster_state, when the major coordinate has reached its goal
    // and the module is busy, the module must deassert busy_o and clear valid_o,
    // even if read_pixel_i is not asserted after the final pixel has been read.
    // This test reads all pixels to completion, then verifies that after completion,
    // further read_pixel_i assertions do not produce new valid pixels and busy_o remains low.
    task test_line_complete_no_read();
        integer wait_cycles;
        begin
            $display("Running test_line_complete_no_read...");
            apply_reset();

            // Draw a short vertical line: (0,0) to (0,3)
            // Major axis is Y, delta_major = 3, delta_minor = 0
            start_line(16'sd0, 16'sd0, 16'sd0, 16'sd3);

            // Wait for busy to be asserted
            while (!busy_o) @(posedge clk);

            // Read all pixels to drive the line to completion
            drain_line();

            // After busy deasserts, valid_o must be low
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o not low after busy deasserted");
            end

            // Verify that after completion, further read_pixel_i assertions
            // do not cause busy_o to re-assert or valid_o to go high.
            // Pulse read_pixel_i a few times and check outputs remain idle.
            repeat (5) begin
                read_pixel();
                if (busy_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: busy_o asserted after line completion");
                end
                if (valid_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o asserted after line completion");
                end
            end

            // Check that we are back in wait_state (by starting a new line without reset)
            start_line(16'sd0, 16'sd0, 16'sd2, 16'sd0);
            @(posedge clk);
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: DUT did not accept new draw_line_i after completion");
            end

            // Drain the second line
            drain_line();
            wait_not_busy();

            $display("test_line_complete_no_read PASSED");
        end
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;

        // Apply initial reset
        apply_reset();

        // Run tests
        test_line_complete();
        test_line_complete_no_read();

        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end

endmodule
