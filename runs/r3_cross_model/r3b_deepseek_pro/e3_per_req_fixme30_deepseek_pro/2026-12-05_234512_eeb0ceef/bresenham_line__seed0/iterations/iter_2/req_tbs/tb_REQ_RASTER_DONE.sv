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

    // Start a line drawing operation and wait until the DUT enters raster_state
    // and produces the first valid pixel.
    task start_line(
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
                @(posedge clk);
            end
            if (!busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not become busy after draw_line");
            end

            // Wait until the DUT enters raster_state and produces first valid pixel
            while (!valid && busy) @(posedge clk);
            if (!busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT became not busy before reaching raster_state");
            end
            read_pixel = 0;
        end
    endtask

    // Read a single pixel from the DUT (when valid is high).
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

    // Read all remaining pixels until busy deasserts.
    // After the final read, verifies that busy_o deasserts and valid_o clears
    // without requiring an extra read pulse.
    task drain_line_with_read;
        begin
            while (busy) begin
                // Wait for a valid pixel
                while (!valid && busy) @(posedge clk);
                if (!busy) begin
                    if (valid !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o is not clear when busy deasserts during read drain");
                    end
                    disable drain_line_with_read;
                end
                read_one_pixel();
            end
            // After loop, busy should be low and valid should be clear
            if (busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after reading all pixels");
            end
            if (valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o is not clear after busy deasserts with reads");
            end
        end
    endtask

    // Read all pixels except the last one, then verify that after the final read
    // the DUT deasserts busy_o and clears valid_o without any extra read.
    // This task counts expected pixels and stops reading one pixel early,
    // then performs the final read and checks completion.
    task drain_line_no_extra_read;
        input integer expected_pixel_count;
        integer pixel_idx;
        begin
            pixel_idx = 0;
            while (busy && (pixel_idx < (expected_pixel_count - 1))) begin
                while (!valid && busy) @(posedge clk);
                if (!busy) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT deasserted busy before all pixels were read");
                end
                read_one_pixel();
                pixel_idx = pixel_idx + 1;
            end

            // Now read the final pixel
            if (!busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT deasserted busy before final pixel read");
            end
            while (!valid && busy) @(posedge clk);
            if (!valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not asserted for final pixel");
            end
            read_one_pixel();

            // After the final read, busy must deassert and valid must clear
            // without any additional read_pixel pulse
            @(posedge clk);
            if (busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o did not deassert after final pixel read");
            end
            if (valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after final pixel read and busy deassert");
            end
        end
    endtask

    // ----------------------------------------------------------------------------
    // Test Scenarios
    // ----------------------------------------------------------------------------
    initial begin
        reset_dut();

        // --------------------------------------------------
        // Scenario 1: line_complete (read all pixels normally)
        // --------------------------------------------------
        $display("Starting line_complete scenario...");
        // Horizontal line from (0,0) to (3,0) -> 4 pixels
        start_line(16'd0, 16'd0, 16'd3, 16'd0);
        drain_line_with_read();
        $display("line_complete scenario PASSED.");

        // --------------------------------------------------
        // Scenario 2: line_complete_no_read
        // Verify that after reading the final pixel, the DUT deasserts busy_o
        // and clears valid_o without requiring an extra read pulse.
        // --------------------------------------------------
        $display("Starting line_complete_no_read scenario...");
        // Vertical line from (0,0) to (0,2) -> 3 pixels
        start_line(16'd0, 16'd0, 16'd0, 16'd2);
        drain_line_no_extra_read(3);
        $display("line_complete_no_read scenario PASSED.");

        // --------------------------------------------------
        // Scenario 3: line_complete after multiple reads then stop
        // Read some pixels, then read the rest normally.
        // --------------------------------------------------
        $display("Starting mixed read then stop scenario...");
        // Line (0,0) to (2,2) -> 3 pixels
        start_line(16'd0, 16'd0, 16'd2, 16'd2);

        // Read the first pixel only
        if (!valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_DONE] Expected valid for first pixel");
        end
        read_one_pixel();

        // Read remaining pixels normally
        drain_line_with_read();

        // Verify DUT is ready for another line
        start_line(16'd0, 16'd0, 16'd1, 16'd0);
        drain_line_with_read();

        $display("Mixed read then stop scenario PASSED.");

        // --------------------------------------------------
        // Scenario 4: exactly one pixel line (0,0) to (0,0)
        // --------------------------------------------------
        $display("Starting single-pixel line scenario...");
        start_line(16'd0, 16'd0, 16'd0, 16'd0);
        drain_line_with_read();

        // Single pixel with no extra read check
        start_line(16'd0, 16'd0, 16'd0, 16'd0);
        drain_line_no_extra_read(1);

        $display("Single-pixel line scenario PASSED.");

        // All checks passed
        $display("ALL TESTS PASSED");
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
