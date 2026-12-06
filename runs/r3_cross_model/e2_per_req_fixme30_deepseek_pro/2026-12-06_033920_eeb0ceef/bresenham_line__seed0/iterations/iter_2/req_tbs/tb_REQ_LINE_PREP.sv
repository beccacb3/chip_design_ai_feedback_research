module tb_REQ_LINE_PREP;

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
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: x_major_o expected %b, got %b", expected_x_major, x_major_o);
        end

        // Check that busy_o is still high (module is processing)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: busy_o expected 1 after line_prep_state, got %b", busy_o);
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
            $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: x_major_o expected %b, got %b", expected_x_major, x_major_o);
        end

        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: busy_o expected 1 after line_prep_state, got %b", busy_o);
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
            $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: x_major_o expected %b (Y major when |dx|==|dy|), got %b", expected_x_major, x_major_o);
        end

        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: busy_o expected 1 after line_prep_state, got %b", busy_o);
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
            $fatal(1, "FAIL: [REQ_LINE_PREP] transition: busy_o expected 1 during line processing, got %b", busy_o);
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
            $fatal(1, "FAIL: [REQ_LINE_PREP] transition: valid_o never asserted within 50 cycles");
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
        $finish;
    end

endmodule
