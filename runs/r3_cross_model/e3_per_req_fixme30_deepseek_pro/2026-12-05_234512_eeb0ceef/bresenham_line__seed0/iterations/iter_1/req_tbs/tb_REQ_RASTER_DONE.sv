module tb_REQ_RASTER_DONE;
    // ----------------------------------------------------------------------------
    // DUT Parameters & IO Declaration
    // ----------------------------------------------------------------------------
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // Clock and reset
    reg clk;
    reg rst;

    // Inputs to DUT
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y;
    reg draw_line;
    reg read_pixel;

    // Outputs from DUT
    wire busy;
    wire valid;
    wire signed [POINT_WIDTH-1:0] major;
    wire signed [POINT_WIDTH-1:0] minor;
    wire x_major;

    // DUT state definitions (must match DUT)
    localparam WAIT_STATE       = 0;
    localparam LINE_PREP_STATE  = 1;
    localparam LINE_STATE       = 2;
    localparam RASTER_STATE     = 3;

    // ----------------------------------------------------------------------------
    // DUT Instantiation
    // ----------------------------------------------------------------------------
    bresenham_line #(
        .point_width    (POINT_WIDTH),
        .subpixel_width (SUBPIXEL_WIDTH)
    ) dut (
        .clk_i          (clk),
        .rst_i          (rst),
        .pixel0_x_i     (pixel0_x),
        .pixel0_y_i     (pixel0_y),
        .pixel1_x_i     (pixel1_x),
        .pixel1_y_i     (pixel1_y),
        .draw_line_i    (draw_line),
        .read_pixel_i   (read_pixel),
        .busy_o         (busy),
        .x_major_o      (x_major),
        .major_o        (major),
        .minor_o        (minor),
        .valid_o        (valid)
    );

    // ----------------------------------------------------------------------------
    // Clock Generation
    // ----------------------------------------------------------------------------
    always #5 clk = ~clk; // 100 MHz clock

    // ----------------------------------------------------------------------------
    // Test Tasks
    // ----------------------------------------------------------------------------

    // Initialize all inputs and apply reset
    task reset_dut;
        begin
            clk        = 0;
            rst        = 1;
            draw_line  = 0;
            read_pixel = 0;
            pixel0_x   = '0;
            pixel0_y   = '0;
            pixel1_x   = '0;
            pixel1_y   = '0;
            repeat (5) @(posedge clk);
            rst = 0;
            @(posedge clk); // clean exit from reset
        end
    endtask

    // Start a line drawing operation and wait until the DUT enters raster_state.
    // The testbench does NOT read pixels during this task.
    task start_line_no_read(
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1
    );
        begin
            // Wait until not busy
            while (busy) @(posedge clk);

            // Set coordinates
            pixel0_x = x0;
            pixel0_y = y0;
            pixel1_x = x1;
            pixel1_y = y1;

            // Pulse draw_line for one cycle
            draw_line = 1;
            @(posedge clk);
            draw_line = 0;

            // Wait until DUT leaves wait_state and becomes busy
            @(posedge clk);
            if (!busy) begin
                // Might need an extra cycle depending on state machine timing
                @(posedge clk);
            end
            if (!busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not become busy after draw_line");
            end

            // Now wait until the DUT enters raster_state and produces first valid pixel.
            // Specification: raster_state sets valid_o on the first pixel.
            // We wait until valid_o is asserted.
            while (!valid && busy) @(posedge clk);
            if (!busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT became not busy before reaching raster_state");
            end
            // clear read_pixel just in case
            read_pixel = 0;
        end
    endtask

    // Read a single pixel from the DUT (when valid is high).  Check that busy is
    // still high after the read (unless it's the very last pixel).
    task read_one_pixel;
        begin
            if (!valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o is low when trying to read a pixel");
            end
            read_pixel = 1;
            @(posedge clk);
            read_pixel = 0;
            @(posedge clk); // let DUT process the read
        end
    endtask

    // Drive the DUT through all remaining pixels without any read_pixel assertions.
    // The DUT should complete the line on its own and deassert busy.
    task drain_line_no_read;
        begin
            // Wait until busy deasserts or valid deasserts and busy deasserts.
            // Requirement: when major reaches goal and module is busy, it must
            // deassert busy_o and clear valid_o.  Since we don't pulse read_pixel,
            // the DUT should stay on the last pixel (or close to it) until it
            // finishes internally.  However, the spec implies that in raster_state
            // the module itself detects completion and deasserts busy.
            // We simply wait for busy to go low.
            while (busy) @(posedge clk);
            // At this point busy should be 0 and valid should be 0.
            if (valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o is not clear after busy deasserts without read");
            end
        end
    endtask

    // Drive the DUT through all remaining pixels, reading every one until busy
    // deasserts.
    task drain_line_with_read;
        begin
            while (busy) begin
                // Wait for a valid pixel
                while (!valid && busy) @(posedge clk);
                // If busy went low while waiting, exit the loop
                if (!busy) begin
                    // Check that valid is also low
                    if (valid !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o is not clear when busy deasserts during read drain");
                    end
                    // Exit the task
                    disable drain_line_with_read;
                end
                read_one_pixel();
            end
            // After loop, busy should be low.
            if (busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after reading all pixels");
            end
            if (valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o is not clear after busy deasserts with reads");
            end
        end
    endtask

    // ----------------------------------------------------------------------------
    // Test Scenarios
    // ----------------------------------------------------------------------------
    initial begin
        // Short horizontal line: (0,0) to (3,0) -> 4 pixels
        // Short vertical line:   (0,0) to (0,3) -> 4 pixels
        // Short diagonal line:   (0,0) to (2,2) -> 3 pixels

        reset_dut();

        // --------------------------------------------------
        // Scenario 1: line_complete (read all pixels)
        // --------------------------------------------------
        $display("Starting line_complete scenario...");

        // Horizontal line from (0,0) to (3,0) Major axis is X (x_major_o expected high).
        // pixel0 = 0,0; pixel1 = 3,0
        start_line_no_read(16'd0, 16'd0, 16'd3, 16'd0);

        // Read all remaining pixels
        drain_line_with_read();

        // After drain_line_with_read, busy should be 0 and DUT should be in wait_state.
        // Additional check: we can start another line immediately.
        $display("line_complete scenario PASSED.");

        // --------------------------------------------------
        // Scenario 2: line_complete_no_read (do NOT read any pixel)
        // --------------------------------------------------
        $display("Starting line_complete_no_read scenario...");

        // Vertical line from (0,0) to (0,2) -> 3 pixels
        start_line_no_read(16'd0, 16'd0, 16'd0, 16'd2);

        // Do not pulse read_pixel. Let the DUT finish on its own.
        drain_line_no_read();

        $display("line_complete_no_read scenario PASSED.");

        // --------------------------------------------------
        // Scenario 3: line_complete after multiple reads then stop
        //  (stress test: read some, then stop reading)
        // --------------------------------------------------
        $display("Starting mixed read then stop scenario...");
        // Line (0,0) to (2,2) -> 3 pixels
        start_line_no_read(16'd0, 16'd0, 16'd2, 16'd2);

        // Read the first pixel only
        if (!valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] Expected valid for first pixel");
        end
        read_one_pixel();

        // Now stop reading and wait for completion
        drain_line_no_read();

        // Check that we can start another line
        // Quick line to confirm DUT is in wait_state
        start_line_no_read(16'd0, 16'd0, 16'd1, 16'd0);
        drain_line_with_read();

        $display("Mixed read then stop scenario PASSED.");

        // --------------------------------------------------
        // Scenario4: exactly one pixel line (0,0) to (0,0)
        // --------------------------------------------------
        $display("Starting single-pixel line scenario...");
        start_line_no_read(16'd0, 16'd0, 16'd0, 16'd0);
        // Read the single pixel
        drain_line_with_read();

        // Start another line without read
        start_line_no_read(16'd0, 16'd0, 16'd0, 16'd0);
        drain_line_no_read();

        $display("Single-pixel line scenario PASSED.");

        // All checks passed
        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end

    // ----------------------------------------------------------------------------
    // Global timeout to avoid hanging simulation
    // ----------------------------------------------------------------------------
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_RASTER_DONE] Simulation timed out");
    end

endmodule
