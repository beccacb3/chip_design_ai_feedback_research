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

    // Task to apply reset and hold for one cycle
    task apply_reset_pulse;
        begin
            rst_i = 1'b1;
            @(posedge clk_i);
            #1;
            rst_i = 1'b0;
        end
    endtask

    // Task to check reset state (outputs at default)
    task check_reset_state;
        begin
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] busy_o not deasserted. Expected 0, got %b", busy_o);
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] valid_o not deasserted. Expected 0, got %b", valid_o);
            end
            if (x_major_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] x_major_o not deasserted. Expected 0, got %b", x_major_o);
            end
            if (major_o !== {POINT_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] major_o not zero. Expected 0, got %d", major_o);
            end
            if (minor_o !== {POINT_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] minor_o not zero. Expected 0, got %d", minor_o);
            end
        end
    endtask

    // Task to drive DUT into a non-idle state
    task drive_to_active_state;
        begin
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1'b1;
            read_pixel_i = 1'b0;
            repeat(3) @(posedge clk_i);
            #1;
        end
    endtask

    // Task to initialize all inputs to known values
    task init_inputs;
        begin
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd0;
            pixel1_y_i = 16'sd0;
            draw_line_i = 1'b0;
            read_pixel_i = 1'b0;
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize signals
        clk_i = 1'b0;
        rst_i = 1'b0;
        init_inputs();

        // Apply initial reset to establish known state
        apply_reset_pulse();
        @(posedge clk_i);
        #1;

        // Verify initial reset state
        check_reset_state();

        // ============================================
        // Test 1: Reset active (while rst_i is high)
        // ============================================
        $display("Test 1: Reset active check");

        // Drive DUT to an active state first
        drive_to_active_state();

        // Assert reset and hold it high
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
        pixel0_x_i = 16'sd5;
        pixel0_y_i = 16'sd5;
        pixel1_x_i = 16'sd20;
        pixel1_y_i = 16'sd20;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        #1;

        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] DUT not operational after reset release. busy_o expected 1, got %b", busy_o);
        end

        // ============================================
        // Test 3: Reset during line drawing
        // ============================================
        $display("Test 3: Reset during line drawing");

        // Apply reset to start fresh
        apply_reset_pulse();
        @(posedge clk_i);
        #1;
        check_reset_state();

        // Start a new line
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

        // Check reset state while reset is active
        check_reset_state();

        // Release reset
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;

        // Check reset state after release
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

        // ============================================
        // Test 5: Asynchronous reset behavior
        // ============================================
        $display("Test 5: Asynchronous reset check");

        // Start operation
        drive_to_active_state();

        // Assert reset without waiting for clock edge
        rst_i = 1'b1;
        #1;

        // Check outputs immediately (asynchronous reset should respond)
        check_reset_state();

        // Release reset
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;
        check_reset_state();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
