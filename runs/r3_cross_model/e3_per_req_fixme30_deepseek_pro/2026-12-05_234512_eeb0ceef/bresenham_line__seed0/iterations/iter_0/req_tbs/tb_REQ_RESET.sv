module tb_REQ_RESET;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // DUT inputs
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;

    // DUT outputs
    wire busy_o;
    wire valid_o;
    wire signed [POINT_WIDTH-1:0] major_o;
    wire signed [POINT_WIDTH-1:0] minor_o;
    wire x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBWIDTH)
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
    task apply_reset;
        begin
            rst_i = 1'b1;
            @(posedge clk_i);
            #1; // small delay to avoid race
            rst_i = 1'b0;
        end
    endtask

    // Task to check reset state
    task check_reset_state;
        begin
            // Check busy_o is deasserted
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] busy_o not deasserted after reset. Expected 0, got %b", busy_o);
            end

            // Check valid_o is deasserted
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] valid_o not deasserted after reset. Expected 0, got %b", valid_o);
            end

            // Check x_major_o is deasserted
            if (x_major_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] x_major_o not deasserted after reset. Expected 0, got %b", x_major_o);
            end

            // Check major_o and minor_o are zero (default)
            if (major_o !== {POINT_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] major_o not zero after reset. Expected 0, got %d", major_o);
            end

            if (minor_o !== {POINT_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] minor_o not zero after reset. Expected 0, got %d", minor_o);
            end
        end
    endtask

    // Task to drive DUT into a non-idle state
    task drive_to_active_state;
        begin
            // Set up some valid coordinates
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1'b1;
            read_pixel_i = 1'b0;

            // Apply a few clocks to move out of wait_state
            repeat(3) @(posedge clk_i);
            #1;
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize signals
        clk_i = 1'b0;
        rst_i = 1'b0;
        pixel0_x_i = 16'sd0;
        pixel0_y_i = 16'sd0;
        pixel1_x_i = 16'sd0;
        pixel1_y_i = 16'sd0;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;

        // Wait for initial clock edges
        repeat(2) @(posedge clk_i);
        #1;

        // ============================================
        // Test 1: Reset active
        // ============================================
        $display("Test 1: Reset active check");

        // Drive DUT to an active state first
        drive_to_active_state();

        // Assert reset
        rst_i = 1'b1;
        @(posedge clk_i);
        #1;

        // Check outputs while reset is active
        check_reset_state();

        // ============================================
        // Test 2: Reset release
        // ============================================
        $display("Test 2: Reset release check");

        // Release reset
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;

        // After reset release, outputs should remain in default state
        check_reset_state();

        // Verify that DUT can start a new operation after reset
        // Drive a new draw command
        pixel0_x_i = 16'sd5;
        pixel0_y_i = 16'sd5;
        pixel1_x_i = 16'sd20;
        pixel1_y_i = 16'sd20;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        #1;

        // Check that busy_o is asserted (indicating DUT is operational)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] DUT not operational after reset release. busy_o expected 1, got %b", busy_o);
        end

        // ============================================
        // Test 3: Reset during line drawing
        // ============================================
        $display("Test 3: Reset during line drawing");

        // First, release reset and start a line
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;

        pixel0_x_i = 16'sd0;
        pixel0_y_i = 16'sd0;
        pixel1_x_i = 16'sd100;
        pixel1_y_i = 16'sd50;
        draw_line_i = 1'b1;
        read_pixel_i = 1'b0;

        // Let it progress to raster_state
        repeat(5) @(posedge clk_i);
        #1;

        // Assert reset while in the middle of drawing
        rst_i = 1'b1;
        @(posedge clk_i);
        #1;

        // Check reset state
        check_reset_state();

        // Release reset
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;

        // Check reset state again
        check_reset_state();

        // ============================================
        // Test 4: Multiple resets
        // ============================================
        $display("Test 4: Multiple resets");

        // Start operation
        drive_to_active_state();

        // Pulse reset multiple times
        repeat(3) begin
            rst_i = 1'b1;
            @(posedge clk_i);
            #1;
            check_reset_state();

            rst_i = 1'b0;
            @(posedge clk_i);
            #1;
            check_reset_state();
        end

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
