module tb_REQ_RESET;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // DUT inputs
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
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
        .clk_i(clk_i),
        .rst_i(rst_i),
        .pixel0_x_i(pixel0_x_i),
        .pixel1_x_i(pixel1_x_i),
        .pixel0_y_i(pixel0_y_i),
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

    // Task to apply reset and hold for specified cycles
    task apply_reset(input int hold_cycles);
        integer i;
        begin
            rst_i = 1'b1;
            for (i = 0; i < hold_cycles; i++) begin
                @(posedge clk_i);
            end
            rst_i = 1'b0;
        end
    endtask

    // Task to check reset state (all outputs at default)
    task check_reset_state;
        begin
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] busy_o not deasserted after reset. Expected 0, got %b", busy_o);
            end

            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] valid_o not deasserted after reset. Expected 0, got %b", valid_o);
            end

            if (x_major_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] x_major_o not deasserted after reset. Expected 0, got %b", x_major_o);
            end

            if (major_o !== {POINT_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] major_o not zero after reset. Expected 0, got %d", major_o);
            end

            if (minor_o !== {POINT_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] minor_o not zero after reset. Expected 0, got %d", minor_o);
            end
        end
    endtask

    // Task to drive DUT into a non-reset active state
    task drive_to_active_state;
        begin
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd10;
            draw_line_i = 1'b1;
            read_pixel_i = 1'b0;

            repeat(3) @(posedge clk_i);

            draw_line_i = 1'b0;

            @(posedge clk_i);
            @(posedge clk_i);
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

        // Wait for initial clock edges
        repeat(2) @(posedge clk_i);

        // ------------------------------------------------------------
        // Test 1: Reset active from idle state
        // ------------------------------------------------------------
        $display("Test 1: Reset active from idle state");
        apply_reset(2);
        @(negedge clk_i);
        check_reset_state();
        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: Reset release and operation check
        // ------------------------------------------------------------
        $display("Test 2: Reset release and operation check");
        // Already reset, now drive to active state
        drive_to_active_state();

        // Check that busy_o is asserted (module is working)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] busy_o not asserted after reset release and draw_line_i. Expected 1, got %b", busy_o);
        end

        // Now apply reset while active
        $display("Test 2a: Apply reset while module is active");
        apply_reset(2);
        @(negedge clk_i);
        check_reset_state();
        $display("Test 2a PASSED");

        // After reset, drive to active again to ensure full recovery
        $display("Test 2b: Drive to active after second reset");
        drive_to_active_state();
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] busy_o not asserted after second reset release. Expected 1, got %b", busy_o);
        end
        $display("Test 2b PASSED");

        // ------------------------------------------------------------
        // Test 3: Reset during raster_state (deeper state check)
        // ------------------------------------------------------------
        $display("Test 3: Reset during raster_state");
        // We are already in active state from Test 2b
        // Pulse read_pixel_i to advance to raster_state if not already
        read_pixel_i = 1'b1;
        repeat(5) @(posedge clk_i);
        read_pixel_i = 1'b0;

        // Apply reset
        apply_reset(2);
        @(negedge clk_i);
        check_reset_state();
        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: Reset with non-zero inputs
        // ------------------------------------------------------------
        $display("Test 4: Reset with non-zero inputs");
        // Set non-zero inputs
        pixel0_x_i = 16'sd100;
        pixel0_y_i = 16'sd200;
        pixel1_x_i = 16'sd300;
        pixel1_y_i = 16'sd400;
        draw_line_i = 1'b1;
        read_pixel_i = 1'b1;

        // Assert reset while inputs are non-zero
        rst_i = 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);

        // Deassert all stimulus inputs while reset is still active
        init_inputs();

        // Release reset
        rst_i = 1'b0;

        // Wait for outputs to settle after reset release
        @(negedge clk_i);

        // Check that outputs are in reset state (no active stimulus present)
        check_reset_state();

        // Verify module remains idle with no stimulus
        @(posedge clk_i);
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] busy_o asserted after reset with no stimulus. Expected 0, got %b", busy_o);
        end
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
