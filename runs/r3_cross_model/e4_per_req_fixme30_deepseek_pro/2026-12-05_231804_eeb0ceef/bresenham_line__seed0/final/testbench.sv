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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not deasserted after reset. Expected 0, got %b", busy_o); end
            end

            if (valid_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o not deasserted after reset. Expected 0, got %b", valid_o); end
            end

            if (x_major_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o not deasserted after reset. Expected 0, got %b", x_major_o); end
            end

            if (major_o !== {POINT_WIDTH{1'b0}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] major_o not zero after reset. Expected 0, got %d", major_o); end
            end

            if (minor_o !== {POINT_WIDTH{1'b0}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] minor_o not zero after reset. Expected 0, got %d", minor_o); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not asserted after reset release and draw_line_i. Expected 1, got %b", busy_o); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not asserted after second reset release. Expected 1, got %b", busy_o); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o asserted after reset with no stimulus. Expected 0, got %b", busy_o); end
        end
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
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

    // Task to initialize all inputs to idle state
    task automatic init_inputs();
        pixel0_x_i = 32'sd0;
        pixel0_y_i = 32'sd0;
        pixel1_x_i = 32'sd0;
        pixel1_y_i = 32'sd0;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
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
        logic expected_x_major;

        // Apply reset to ensure clean state
        apply_reset();
        init_inputs();

        // Set points where |dx| > |dy|
        // x0=0, y0=0, x1=100, y1=30
        // xdiff = 100, ydiff = 30
        drive_and_wait_line_prep(32'sd0, 32'sd0, 32'sd100, 32'sd30);

        // Calculate expected values
        xdiff = 32'sd100;
        ydiff = 32'sd30;
        expected_x_major = 1'b1;

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o); end
        end

        // Check busy_o is asserted
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: busy_o expected 1, got %b", busy_o); end
        end

        // Wait for transition to line_state (next state after line_prep_state)
        // In line_state, valid_o should eventually be asserted when read_pixel_i is high
        // But for this test, we just need to verify line_prep_state behavior.
        // The state machine should move to line_state automatically.
        // We'll check that busy_o remains high (processing continues)
        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: busy_o should remain high after line_prep_state"); end
        end

        $display("PASS: x_major_selected check passed");
    endtask

    // Task to check y_major_selected scenario
    task automatic check_y_major_selected();
        logic expected_x_major;

        // Apply reset to ensure clean state
        apply_reset();
        init_inputs();

        // Set points where |dy| > |dx|
        // x0=0, y0=0, x1=30, y1=100
        // xdiff = 30, ydiff = 100
        drive_and_wait_line_prep(32'sd0, 32'sd0, 32'sd30, 32'sd100);

        expected_x_major = 1'b0;

        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o); end
        end

        // Check busy_o is asserted
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: busy_o expected 1, got %b", busy_o); end
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: busy_o should remain high after line_prep_state"); end
        end

        $display("PASS: y_major_selected check passed");
    endtask

    // Task to check equal_axis_deltas scenario
    task automatic check_equal_axis_deltas();
        logic expected_x_major;

        // Apply reset to ensure clean state
        apply_reset();
        init_inputs();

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o); end
        end

        // Check busy_o is asserted
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: busy_o expected 1, got %b", busy_o); end
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: busy_o should remain high after line_prep_state"); end
        end

        $display("PASS: equal_axis_deltas check passed");
    endtask

    // Additional check: negative differences (absolute value used)
    task automatic check_negative_differences();
        logic expected_x_major;

        // Apply reset to ensure clean state
        apply_reset();
        init_inputs();

        // Set points with negative differences, |dx| > |dy|
        // x0=100, y0=100, x1=0, y1=50
        // xdiff = 100, ydiff = 50
        drive_and_wait_line_prep(32'sd100, 32'sd100, 32'sd0, 32'sd50);

        expected_x_major = 1'b1;

        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_x_major: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o); end
        end

        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_x_major: busy_o expected 1, got %b", busy_o); end
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_x_major: busy_o should remain high after line_prep_state"); end
        end

        // Now test with |dy| > |dx| and negative values
        // x0=50, y0=100, x1=0, y1=0
        // xdiff = 50, ydiff = 100
        apply_reset();
        init_inputs();
        drive_and_wait_line_prep(32'sd50, 32'sd100, 32'sd0, 32'sd0);

        expected_x_major = 1'b0;

        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_y_major: x_major_o expected %b, got %b",
                   expected_x_major, x_major_o); end
        end

        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_y_major: busy_o expected 1, got %b", busy_o); end
        end

        @(posedge clk_i);
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] negative_differences_y_major: busy_o should remain high after line_prep_state"); end
        end

        $display("PASS: negative_differences checks passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk_i = 1'b0;
        rst_i = 1'b0;
        init_inputs();

        // Apply initial reset
        apply_reset();

        // Run all test scenarios
        $display("Starting REQ_LINE_PREP tests...");

        check_x_major_selected();
        check_y_major_selected();
        check_equal_axis_deltas();
        check_negative_differences();

        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LINE_STATE_INIT =====
module tb_REQ_LINE_STATE_INIT;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam WAIT_STATE = 0;
    localparam LINE_PREP_STATE = 1;
    localparam LINE_STATE = 2;
    localparam RASTER_STATE = 3;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [POINT_WIDTH-1:0] major_o;
    logic signed [POINT_WIDTH-1:0] minor_o;
    logic x_major_o;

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

    // Helper function: extract integer part from fixed-point
    function automatic logic signed [POINT_WIDTH-1:0] get_int_part(input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] val);
        return val[POINT_WIDTH-1:0];
    endfunction

    // Helper function: check if a pixel is inside screen (non-negative integer part)
    function automatic logic is_inside_screen(input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x, y);
        return (get_int_part(x) >= 0) && (get_int_part(y) >= 0);
    endfunction

    // Task: reset the DUT
    task automatic reset_dut();
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask

    // Task: drive draw_line_i pulse and wait for line_prep_state to complete
    task automatic start_line_draw(
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1, y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        draw_line_i = 0;
        // Wait for line_prep_state to finish (busy_o goes high during line_prep_state)
        // After line_prep_state, DUT goes to line_state on next cycle
        // We need to wait until we are in line_state
        // The DUT transitions: wait_state -> line_prep_state (on draw_line_i) -> line_state (next cycle) -> raster_state (next cycle)
        // So after asserting draw_line_i, we wait 2 cycles to be in line_state
        @(posedge clk_i); // transition to line_prep_state
        @(posedge clk_i); // transition to line_state
    endtask

    // Task: verify line_state outputs and transition
    task automatic verify_line_state(
        input logic expected_x_major,
        input logic signed [POINT_WIDTH-1:0] expected_major,
        input logic signed [POINT_WIDTH-1:0] expected_minor,
        input logic signed [POINT_WIDTH-1:0] expected_major_goal,
        input logic expected_valid,
        input string scenario_name
    );
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %b, got %b",
                   scenario_name, expected_x_major, x_major_o); end
        end

        // Check major_o
        if (major_o !== expected_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %d, got %d",
                   scenario_name, expected_major, major_o); end
        end

        // Check minor_o
        if (minor_o !== expected_minor) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %d, got %d",
                   scenario_name, expected_minor, minor_o); end
        end

        // Check busy_o is high
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high, got %b",
                   scenario_name, busy_o); end
        end

        // Check valid_o
        if (valid_o !== expected_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %b, got %b",
                   scenario_name, expected_valid, valid_o); end
        end

        // Check transition to raster_state on next cycle
        @(posedge clk_i);
        // After line_state, DUT should be in raster_state (busy_o still high)
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: Did not transition to raster_state (busy_o not high after line_state)",
                   scenario_name); end
        end
        // valid_o should be low in raster_state until read_pixel_i is asserted
        // (not strictly required by this REQ, but we check that we left line_state)
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        reset_dut();

        // ============================================
        // Scenario 1: x_major_init, left_inside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // x_major: |dx| >= |dy|
            // left_inside: left pixel (x0,y0) has non-negative integer parts
            x0 = 32'sh0001_0000; // 1.0
            y0 = 32'sh0002_0000; // 2.0
            x1 = 32'sh0005_0000; // 5.0
            y1 = 32'sh0003_0000; // 3.0

            expected_x_major = 1'b1;
            expected_major = get_int_part(x0); // 1
            expected_minor = get_int_part(y0); // 2
            expected_major_goal = get_int_part(x1); // 5
            expected_valid = is_inside_screen(x0, y0); // 1

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "x_major_init_left_inside");
        end

        // Reset between tests
        reset_dut();

        // ============================================
        // Scenario 2: x_major_init, left_outside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // x_major: |dx| >= |dy|
            // left_outside: left pixel (x0,y0) has negative integer part
            x0 = 32'shFFFF_0000; // -1.0
            y0 = 32'sh0002_0000; // 2.0
            x1 = 32'sh0005_0000; // 5.0
            y1 = 32'sh0003_0000; // 3.0

            expected_x_major = 1'b1;
            expected_major = get_int_part(x0); // -1
            expected_minor = get_int_part(y0); // 2
            expected_major_goal = get_int_part(x1); // 5
            expected_valid = is_inside_screen(x0, y0); // 0

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "x_major_init_left_outside");
        end

        // Reset between tests
        reset_dut();

        // ============================================
        // Scenario 3: y_major_init, left_inside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // y_major: |dy| > |dx|
            // left_inside: left pixel (x0,y0) has non-negative integer parts
            x0 = 32'sh0001_0000; // 1.0
            y0 = 32'sh0002_0000; // 2.0
            x1 = 32'sh0003_0000; // 3.0
            y1 = 32'sh0006_0000; // 6.0

            expected_x_major = 1'b0;
            expected_major = get_int_part(y0); // 2
            expected_minor = get_int_part(x0); // 1
            expected_major_goal = get_int_part(y1); // 6
            expected_valid = is_inside_screen(x0, y0); // 1

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "y_major_init_left_inside");
        end

        // Reset between tests
        reset_dut();

        // ============================================
        // Scenario 4: y_major_init, left_outside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // y_major: |dy| > |dx|
            // left_outside: left pixel (x0,y0) has negative integer part in y
            x0 = 32'sh0001_0000; // 1.0
            y0 = 32'shFFFF_0000; // -1.0
            x1 = 32'sh0003_0000; // 3.0
            y1 = 32'sh0006_0000; // 6.0

            expected_x_major = 1'b0;
            expected_major = get_int_part(y0); // -1
            expected_minor = get_int_part(x0); // 1
            expected_major_goal = get_int_part(y1); // 6
            expected_valid = is_inside_screen(x0, y0); // 0

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "y_major_init_left_outside");
        end

        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_LINE_STATE_INIT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
