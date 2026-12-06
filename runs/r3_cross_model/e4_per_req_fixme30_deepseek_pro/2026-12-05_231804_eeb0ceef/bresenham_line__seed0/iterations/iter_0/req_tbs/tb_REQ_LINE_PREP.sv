module tb_REQ_LINE_PREP;

    // DUT parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;
    localparam wait_state = 0, line_prep_state = 1, line_state = 2, raster_state = 3;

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
    task automatic apply_reset();
        rst_i = 1'b1;
        @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);
    endtask

    // Task to drive inputs and wait for line_prep_state
    task automatic drive_and_wait_line_prep(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1
    );
        // Drive inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        read_pixel_i = 1'b0;

        // Wait for state transition to line_prep_state
        @(posedge clk_i);
        draw_line_i = 1'b0;

        // Wait until busy_o is asserted (should happen in line_prep_state)
        // According to spec, busy_o indicates processing
        // We'll wait a couple of cycles to ensure we're in line_prep_state
        repeat(2) @(posedge clk_i);
    endtask

    // Task to check x_major_selected scenario
    task automatic check_x_major_selected();
        logic signed [31:0] xdiff, ydiff;
        logic signed [31:0] expected_delta_major, expected_delta_minor;
        logic expected_x_major;

        // Set points where |dx| > |dy|
        // x0=0, y0=0, x1=100, y1=30
        // xdiff = 100, ydiff = 30
        drive_and_wait_line_prep(32'sd0, 32'sd0, 32'sd100, 32'sd30);

        // Calculate expected values
        xdiff = 32'sd100;
        ydiff = 32'sd30;
        expected_x_major = 1'b1;
        expected_delta_major = xdiff;
        expected_delta_minor = ydiff;

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o);
        end

        // Check busy_o is asserted
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: busy_o expected 1, got %b", busy_o);
        end

        // We cannot directly observe delta_major/delta_minor, but we can infer
        // from subsequent behavior. For now, we check x_major_o and busy_o.
        // The spec says delta_major/delta_minor are set internally.
        // We'll verify indirectly by checking that the module transitions to line_state
        // and eventually produces valid output with correct major/minor behavior.

        // Wait for transition to line_state (next state after line_prep_state)
        // In line_state, valid_o should eventually be asserted when read_pixel_i is high
        // But for this test, we just need to verify line_prep_state behavior.
        // The state machine should move to line_state automatically.
        // We'll check that busy_o remains high (processing continues)
        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: busy_o should remain high after line_prep_state");
        end

        $display("PASS: x_major_selected check passed");
    endtask

    // Task to check y_major_selected scenario
    task automatic check_y_major_selected();
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;

        // Set points where |dy| > |dx|
        // x0=0, y0=0, x1=30, y1=100
        // xdiff = 30, ydiff = 100
        drive_and_wait_line_prep(32'sd0, 32'sd0, 32'sd30, 32'sd100);

        expected_x_major = 1'b0;

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o);
        end

        // Check busy_o is asserted
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: busy_o expected 1, got %b", busy_o);
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: busy_o should remain high after line_prep_state");
        end

        $display("PASS: y_major_selected check passed");
    endtask

    // Task to check equal_axis_deltas scenario
    task automatic check_equal_axis_deltas();
        logic expected_x_major;

        // Set points where |dx| == |dy|
        // x0=0, y0=0, x1=50, y1=50
        // xdiff = 50, ydiff = 50
        drive_and_wait_line_prep(32'sd0, 32'sd0, 32'sd50, 32'sd50);

        // According to spec: "If the absolute x difference is greater than the absolute y difference,
        // the major axis is X... Otherwise, the major axis is Y"
        // When equal, "Otherwise" applies, so x_major_o should be 0 (Y major)
        expected_x_major = 1'b0;

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o);
        end

        // Check busy_o is asserted
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: busy_o expected 1, got %b", busy_o);
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: busy_o should remain high after line_prep_state");
        end

        $display("PASS: equal_axis_deltas check passed");
    endtask

    // Additional check: negative differences (absolute value used)
    task automatic check_negative_differences();
        logic expected_x_major;

        // Set points with negative differences, |dx| > |dy|
        // x0=100, y0=100, x1=0, y1=50
        // xdiff = 100, ydiff = 50
        drive_and_wait_line_prep(32'sd100, 32'sd100, 32'sd0, 32'sd50);

        expected_x_major = 1'b1;

        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_x_major: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o);
        end

        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_x_major: busy_o expected 1, got %b", busy_o);
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_x_major: busy_o should remain high after line_prep_state");
        end

        // Now test with |dy| > |dx| and negative values
        // x0=50, y0=100, x1=0, y1=0
        // xdiff = 50, ydiff = 100
        drive_and_wait_line_prep(32'sd50, 32'sd100, 32'sd0, 32'sd0);

        expected_x_major = 1'b0;

        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_y_major: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o);
        end

        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_y_major: busy_o expected 1, got %b", busy_o);
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_y_major: busy_o should remain high after line_prep_state");
        end

        $display("PASS: negative_differences checks passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk_i = 1'b0;
        rst_i = 1'b0;
        pixel0_x_i = 32'sd0;
        pixel0_y_i = 32'sd0;
        pixel1_x_i = 32'sd0;
        pixel1_y_i = 32'sd0;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;

        // Apply reset
        apply_reset();

        // Run all test scenarios
        $display("Starting REQ_LINE_PREP tests...");

        check_x_major_selected();
        check_y_major_selected();
        check_equal_axis_deltas();
        check_negative_differences();

        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        $finish;
    end

endmodule
