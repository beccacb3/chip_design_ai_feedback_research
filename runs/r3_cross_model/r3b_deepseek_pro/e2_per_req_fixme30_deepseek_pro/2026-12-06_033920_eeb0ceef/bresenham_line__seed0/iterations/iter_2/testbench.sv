`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 after reset, got %b", busy_o); end
            end
            // Check valid_o is deasserted
            if (valid_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 after reset, got %b", valid_o); end
            end
            // Check x_major_o is deasserted
            if (x_major_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 after reset, got %b", x_major_o); end
            end
            // Check major_o is 0
            if (major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] major_o not 0 after reset, got %d", major_o); end
            end
            // Check minor_o is 0
            if (minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] minor_o not 0 after reset, got %d", minor_o); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 immediately after async reset, got %b", busy_o); end
        end
        if (valid_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 immediately after async reset, got %b", valid_o); end
        end
        if (x_major_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 immediately after async reset, got %b", x_major_o); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LINE_PREP =====
module tb_REQ_LINE_PREP;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [point_width-1:-subpixel_width] pixel0_x_i;
    logic signed [point_width-1:-subpixel_width] pixel1_x_i;
    logic signed [point_width-1:-subpixel_width] pixel0_y_i;
    logic signed [point_width-1:-subpixel_width] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [point_width-1:0] major_o;
    logic signed [point_width-1:0] minor_o;
    logic x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(point_width),
        .subpixel_width(subpixel_width)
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
        rst_i = 1'b0;
        @(posedge clk_i);
    endtask

    // Task to initiate line drawing and wait until line_prep_state has completed.
    // After this task returns, x_major_o reflects the decision made in line_prep_state.
    task automatic start_line_and_wait_for_line_prep_done(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1
    );
        // Apply inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;

        // Wait for busy_o to assert, indicating the FSM has left wait_state
        while (!busy_o) begin
            @(posedge clk_i);
        end

        // At this point, the DUT is in line_prep_state or has just entered it.
        // Wait one more cycle for line_prep_state to complete and x_major_o to update.
        @(posedge clk_i);
    endtask

    // Helper function to compute absolute difference
    function automatic [point_width-1:-subpixel_width] abs_diff(
        input signed [point_width-1:-subpixel_width] a,
        input signed [point_width-1:-subpixel_width] b
    );
        if (a > b)
            abs_diff = a - b;
        else
            abs_diff = b - a;
    endfunction

    // Test scenario: x_major_selected
    task automatic test_x_major_selected;
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:-subpixel_width] xdiff, ydiff;
        logic expected_x_major;

        $display("Running test_x_major_selected...");

        // Choose points where |dx| > |dy|
        x0 = 32'sh0000_0000;  // 0.0
        y0 = 32'sh0000_0000;  // 0.0
        x1 = 32'sh000A_0000;  // 10.0
        y1 = 32'sh0003_0000;  // 3.0

        apply_reset();

        // Start line drawing and wait for line_prep_state to complete
        start_line_and_wait_for_line_prep_done(x0, y0, x1, y1);

        // Compute expected values
        xdiff = abs_diff(x0, x1);
        ydiff = abs_diff(y0, y1);
        expected_x_major = 1'b1;  // |dx| > |dy| => X major

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: x_major_o expected %b, got %b", expected_x_major, x_major_o); end
        end

        // Check that busy_o is still high (module is processing)
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: busy_o expected 1 after line_prep_state, got %b", busy_o); end
        end

        $display("PASS: test_x_major_selected");
    endtask

    // Test scenario: y_major_selected
    task automatic test_y_major_selected;
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:-subpixel_width] xdiff, ydiff;
        logic expected_x_major;

        $display("Running test_y_major_selected...");

        // Choose points where |dy| > |dx|
        x0 = 32'sh0000_0000;  // 0.0
        y0 = 32'sh0000_0000;  // 0.0
        x1 = 32'sh0003_0000;  // 3.0
        y1 = 32'sh000A_0000;  // 10.0

        apply_reset();

        start_line_and_wait_for_line_prep_done(x0, y0, x1, y1);

        xdiff = abs_diff(x0, x1);
        ydiff = abs_diff(y0, y1);
        expected_x_major = 1'b0;  // |dy| > |dx| => Y major

        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: x_major_o expected %b, got %b", expected_x_major, x_major_o); end
        end

        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: busy_o expected 1 after line_prep_state, got %b", busy_o); end
        end

        $display("PASS: test_y_major_selected");
    endtask

    // Test scenario: equal_axis_deltas
    task automatic test_equal_axis_deltas;
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:-subpixel_width] xdiff, ydiff;
        logic expected_x_major;

        $display("Running test_equal_axis_deltas...");

        // Choose points where |dx| == |dy|
        x0 = 32'sh0000_0000;  // 0.0
        y0 = 32'sh0000_0000;  // 0.0
        x1 = 32'sh0005_0000;  // 5.0
        y1 = 32'sh0005_0000;  // 5.0

        apply_reset();

        start_line_and_wait_for_line_prep_done(x0, y0, x1, y1);

        xdiff = abs_diff(x0, x1);
        ydiff = abs_diff(y0, y1);

        // When |dx| == |dy|, the condition "absolute x difference > absolute y difference" is false,
        // so x_major_o should be 0 (Y major).
        expected_x_major = 1'b0;

        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: x_major_o expected %b (Y major when |dx|==|dy|), got %b", expected_x_major, x_major_o); end
        end

        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: busy_o expected 1 after line_prep_state, got %b", busy_o); end
        end

        $display("PASS: test_equal_axis_deltas");
    endtask

    // Additional test: verify transition to line_state after line_prep_state
    task automatic test_transition_to_line_state;
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        integer wait_count;
        logic valid_seen;

        $display("Running test_transition_to_line_state...");

        x0 = 32'sh0000_0000;
        y0 = 32'sh0000_0000;
        x1 = 32'sh000A_0000;
        y1 = 32'sh0003_0000;

        apply_reset();

        // Assert draw_line_i
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;

        // Wait for busy_o to assert
        while (!busy_o) begin
            @(posedge clk_i);
        end

        // After line_prep_state completes, the DUT transitions to line_state,
        // then to raster_state. Check that busy_o remains high during processing.
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] transition: busy_o expected 1 during line processing, got %b", busy_o); end
        end

        // The module should eventually produce valid output (valid_o high).
        // Wait up to 50 cycles for valid_o to assert.
        valid_seen = 1'b0;
        for (wait_count = 0; wait_count < 50; wait_count = wait_count + 1) begin
            if (valid_o) begin
                valid_seen = 1'b1;
                wait_count = 50;  // exit loop without using break
            end else begin
                @(posedge clk_i);
            end
        end

        if (!valid_seen) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] transition: valid_o never asserted within 50 cycles"); end
        end

        $display("PASS: test_transition_to_line_state");
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;

        // Release reset
        repeat(2) @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);

        // Run all tests
        test_x_major_selected();
        test_y_major_selected();
        test_equal_axis_deltas();
        test_transition_to_line_state();

        $display("PASS: [REQ_LINE_PREP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;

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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: Timeout waiting for busy to deassert"); end
                end
            end

            // After busy deasserts, check that valid_o is low
            if (valid_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: valid_o not low after busy deasserted"); end
            end

            // Check that we are back in wait_state (by starting a new line without reset)
            // If FSM is in wait_state, a new draw_line_i should be accepted.
            start_line(16'sd0, 16'sd0, 16'sd2, 16'sd0);
            @(posedge clk);
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete: DUT did not accept new draw_line_i after completion"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o not low after busy deasserted"); end
            end

            // Verify that after completion, further read_pixel_i assertions
            // do not cause busy_o to re-assert or valid_o to go high.
            // Pulse read_pixel_i a few times and check outputs remain idle.
            repeat (5) begin
                read_pixel();
                if (busy_o !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: busy_o asserted after line completion"); end
                end
                if (valid_o !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: valid_o asserted after line completion"); end
                end
            end

            // Check that we are back in wait_state (by starting a new line without reset)
            start_line(16'sd0, 16'sd0, 16'sd2, 16'sd0);
            @(posedge clk);
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] line_complete_no_read: DUT did not accept new draw_line_i after completion"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
