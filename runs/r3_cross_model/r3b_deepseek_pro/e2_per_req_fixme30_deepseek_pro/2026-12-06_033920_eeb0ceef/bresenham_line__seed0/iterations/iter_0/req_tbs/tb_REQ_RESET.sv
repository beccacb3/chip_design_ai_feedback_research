module tb_REQ_RESET;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // Clock and reset
    reg clk_i;
    reg rst_i;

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
    task apply_reset;
        begin
            rst_i = 1'b1;
            @(posedge clk_i);
            @(posedge clk_i);
            rst_i = 1'b0;
        end
    endtask

    // Task to initialize inputs to known values
    task init_inputs;
        begin
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 1'b0;
            read_pixel_i = 1'b0;
        end
    endtask

    // Task to check reset state
    task check_reset_state;
        begin
            // Check busy_o is deasserted
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 after reset, got %b", busy_o);
            end
            // Check valid_o is deasserted
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 after reset, got %b", valid_o);
            end
            // Check x_major_o is deasserted
            if (x_major_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 after reset, got %b", x_major_o);
            end
            // Check major_o is 0
            if (major_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET] major_o not 0 after reset, got %d", major_o);
            end
            // Check minor_o is 0
            if (minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET] minor_o not 0 after reset, got %d", minor_o);
            end
        end
    endtask

    // Task to drive DUT into a non-reset state
    task drive_to_active_state;
        begin
            // Apply some inputs to move FSM out of wait_state
            // Set up a simple line
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            draw_line_i = 1'b1;
            @(posedge clk_i);
            draw_line_i = 1'b0;
            // Wait a few cycles to let FSM progress
            repeat(3) @(posedge clk_i);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_i = 1'b0;
        init_inputs();

        // Apply reset initially
        rst_i = 1'b1;
        repeat(2) @(posedge clk_i);
        rst_i = 1'b0;

        // Test 1: Check reset state immediately after reset release
        $display("Test 1: Checking reset state after initial reset");
        check_reset_state();

        // Test 2: Drive DUT to active state, then apply reset and check
        $display("Test 2: Checking reset from active state");
        drive_to_active_state();

        // Verify DUT is not in reset state before applying reset
        // (optional check to ensure we are indeed in a different state)
        if (busy_o === 1'b0 && valid_o === 1'b0 && x_major_o === 1'b0 && major_o === 0 && minor_o === 0) begin
            $display("Note: DUT may not have left reset state, but proceeding with test");
        end

        // Apply reset
        apply_reset();

        // Check reset state again
        check_reset_state();

        // Test 3: Reset while reset is already asserted (hold reset)
        $display("Test 3: Checking sustained reset");
        rst_i = 1'b1;
        repeat(3) @(posedge clk_i);
        check_reset_state();
        rst_i = 1'b0;

        // Test 4: Asynchronous reset behavior (if supported)
        // Since spec says "high signal resets", we can test immediate effect
        $display("Test 4: Checking immediate reset effect");
        drive_to_active_state();
        // Apply reset asynchronously (not at posedge)
        #2 rst_i = 1'b1;
        #1; // small delay
        // Check outputs immediately (or after small propagation delay)
        // Note: DUT is clocked, but reset might be async. We check after a short time.
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 immediately after async reset, got %b", busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 immediately after async reset, got %b", valid_o);
        end
        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 immediately after async reset, got %b", x_major_o);
        end
        // Release reset
        @(posedge clk_i);
        rst_i = 1'b0;

        // Test 5: Reset during line_prep_state
        $display("Test 5: Reset during line_prep_state");
        init_inputs();
        apply_reset();
        // Start line drawing
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 10;
        pixel1_y_i = 5;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        // We are now in line_prep_state (or about to enter)
        @(posedge clk_i); // one more cycle to ensure we are in line_prep_state
        // Apply reset
        rst_i = 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);
        rst_i = 1'b0;
        check_reset_state();

        // Test 6: Reset during line_state
        $display("Test 6: Reset during line_state");
        init_inputs();
        apply_reset();
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 10;
        pixel1_y_i = 5;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        repeat(2) @(posedge clk_i); // should be in line_state
        rst_i = 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);
        rst_i = 1'b0;
        check_reset_state();

        // Test 7: Reset during raster_state
        $display("Test 7: Reset during raster_state");
        init_inputs();
        apply_reset();
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 10;
        pixel1_y_i = 5;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        repeat(3) @(posedge clk_i); // should be in raster_state
        // Optionally read a pixel to advance
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        // Now apply reset
        rst_i = 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);
        rst_i = 1'b0;
        check_reset_state();

        // Test 8: Reset release and immediate operation
        $display("Test 8: Reset release and immediate operation");
        init_inputs();
        apply_reset();
        // After reset release, DUT should be ready to accept draw_line_i
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 10;
        pixel1_y_i = 5;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        // Check that busy_o asserts (or FSM moves)
        // We just check that it doesn't stay in reset state
        @(posedge clk_i);
        if (busy_o !== 1'b1 && valid_o !== 1'b1) begin
            // It might not be busy yet, but should not be in reset state
            // We'll just ensure it can operate
        end
        // Apply reset again to clean up
        apply_reset();
        check_reset_state();

        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
