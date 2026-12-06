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

    // Local helper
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

    // Task to start a line drawing
    task start_line(input signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1);
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk);
        draw_line_i = 0;
    endtask

    // Task to read a pixel (pulse read_pixel_i)
    task read_pixel();
        read_pixel_i = 1;
        @(posedge clk);
        read_pixel_i = 0;
    endtask

    // Task to wait until busy_o is deasserted
    task wait_not_busy();
        while (busy_o) begin
            @(posedge clk);
        end
    endtask

    // Task to advance N clock cycles
    task tick(input int n);
        repeat (n) @(posedge clk);
    endtask

    // ------------------------------------------------------------
    // Test: line_complete
    // Description: In raster_state, when the major coordinate has
    // reached its goal and the module is busy, the module must
    // deassert busy_o and clear valid_o, indicating the line
    // drawing is complete. The FSM then transitions back to
    // wait_state.
    // ------------------------------------------------------------
    task test_line_complete();
        integer i;
        reg prev_busy;
        reg prev_valid;
        reg [POINT_WIDTH-1:0] prev_major;
        reg [POINT_WIDTH-1:0] prev_minor;
        reg x_major;
        reg signed [POINT_WIDTH-1:0] goal;
        reg signed [POINT_WIDTH-1:0] major_val;
        reg signed [POINT_WIDTH-1:0] minor_val;
        reg done;

        $display("Running test_line_complete...");

        apply_reset();

        // Use a simple horizontal line: (0,0) to (5,0)
        // Major axis is X, goal = 5
        start_line(0, 0, 5, 0);

        // Wait for busy to be asserted
        while (!busy_o) @(posedge clk);

        // Read pixels until the line is complete
        done = 0;
        while (!done) begin
            // Wait for valid_o to be asserted
            while (!valid_o && busy_o) @(posedge clk);

            if (!busy_o && !valid_o) begin
                // Line complete without final valid? Should not happen
                // but we check later.
                done = 1;
            end else if (valid_o) begin
                // Capture current state
                prev_busy = busy_o;
                prev_valid = valid_o;
                prev_major = major_o;
                prev_minor = minor_o;
                x_major = x_major_o;

                // Read the pixel
                read_pixel();

                // After read, if major reached goal, next cycle should
                // deassert busy and valid.
                // We need to know the goal. For horizontal line, goal = 5.
                // We can detect when major_o == 5 and valid_o is high.
                if (prev_major == 5 && prev_valid) begin
                    // Next cycle: busy should go low, valid should go low
                    @(posedge clk);
                    if (busy_o !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: busy_o not deasserted after reaching goal");
                    end
                    if (valid_o !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o not deasserted after reaching goal");
                    end
                    done = 1;
                end
            end
        end

        // After busy deasserted, check that we can start a new line
        // (FSM is in wait_state)
        start_line(0, 0, 3, 3);
        while (!busy_o) @(posedge clk);
        // If we reach here, FSM transitioned correctly
        $display("line_complete: PASSED");
    endtask

    // ------------------------------------------------------------
    // Test: line_complete_no_read
    // Description: In raster_state, when the major coordinate has
    // reached its goal and the module is busy, but read_pixel_i
    // is not asserted, the module must still deassert busy_o and
    // clear valid_o, indicating the line drawing is complete.
    // The FSM then transitions back to wait_state.
    // ------------------------------------------------------------
    task test_line_complete_no_read();
        integer i;
        reg prev_busy;
        reg prev_valid;
        reg [POINT_WIDTH-1:0] prev_major;
        reg [POINT_WIDTH-1:0] prev_minor;
        reg x_major;
        reg done;

        $display("Running test_line_complete_no_read...");

        apply_reset();

        // Use a simple vertical line: (0,0) to (0,4)
        // Major axis is Y, goal = 4
        start_line(0, 0, 0, 4);

        // Wait for busy to be asserted
        while (!busy_o) @(posedge clk);

        // Read pixels until the last pixel is valid, but do NOT read the last pixel
        done = 0;
        while (!done) begin
            // Wait for valid_o to be asserted
            while (!valid_o && busy_o) @(posedge clk);

            if (!busy_o && !valid_o) begin
                done = 1;
            end else if (valid_o) begin
                prev_busy = busy_o;
                prev_valid = valid_o;
                prev_major = major_o;
                prev_minor = minor_o;
                x_major = x_major_o;

                // For vertical line, major is Y. Goal is 4.
                if (prev_major == 4 && prev_valid) begin
                    // Do NOT read this pixel. Instead, just wait.
                    // The module should eventually deassert busy and valid
                    // without needing read_pixel_i.
                    // Wait a few cycles to see if busy deasserts.
                    repeat (5) @(posedge clk);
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
                end
            end
        end

        // After busy deasserted, check that we can start a new line
        start_line(0, 0, 2, 2);
        while (!busy_o) @(posedge clk);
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

        // Apply reset at start
        apply_reset();

        // Run tests
        test_line_complete();
        test_line_complete_no_read();

        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end

endmodule
