`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [15:-16] pixel0_x_i;
    logic signed [15:-16] pixel0_y_i;
    logic signed [15:-16] pixel1_x_i;
    logic signed [15:-16] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [15:0] major_o;
    logic signed [15:0] minor_o;
    logic x_major_o;
    
    // Clock generation
    logic clk;
    initial clk = 0;
    always #5 clk = ~clk;
    assign clk_i = clk;
    
    // DUT instantiation
    bresenham_line dut (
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
    
    // Task to apply reset
    task apply_reset();
        rst_i = 1;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        // Check busy_o is deasserted
        if (busy_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: busy_o not deasserted after reset, got %b", scenario, busy_o); end
        end
        
        // Check valid_o is deasserted
        if (valid_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: valid_o not deasserted after reset, got %b", scenario, valid_o); end
        end
        
        // Check x_major_o is deasserted
        if (x_major_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: x_major_o not deasserted after reset, got %b", scenario, x_major_o); end
        end
        
        // Check major_o and minor_o are zero
        if (major_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: major_o not zero after reset, got %d", scenario, major_o); end
        end
        
        if (minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: minor_o not zero after reset, got %d", scenario, minor_o); end
        end
    endtask
    
    // Task to drive inputs to non-default values
    task drive_non_default_inputs();
        pixel0_x_i = 32'sd100;
        pixel0_y_i = 32'sd200;
        pixel1_x_i = 32'sd300;
        pixel1_y_i = 32'sd400;
        draw_line_i = 1;
        read_pixel_i = 1;
    endtask
    
    // Task to drive inputs to default values
    task drive_default_inputs();
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
    endtask
    
    // Test scenario: reset_active
    task test_reset_active();
        // Initialize inputs
        drive_default_inputs();
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Verify FSM is in wait_state by checking that no drawing starts
        // without draw_line_i
        @(posedge clk_i);
        #1;
        check_reset_state("reset_active_after_clock");
        
        // Verify DUT can accept new drawing after reset
        // This tests that reset properly initialized the FSM
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        
        // After reset, DUT should be in wait_state and accept draw_line_i
        // busy_o should assert as the module starts processing
        if (busy_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active: DUT did not become busy after draw_line_i post-reset"); end
        end
        
        // Reset again to clear any state
        apply_reset();
        check_reset_state("reset_active_after_draw_attempt");
    endtask
    
    // Test scenario: reset_release
    task test_reset_release();
        // First, put DUT into a non-default state
        drive_non_default_inputs();
        @(posedge clk_i);
        #1;
        
        // Now apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_release");
        
        // Verify DUT remains in reset state after release
        @(posedge clk_i);
        #1;
        check_reset_state("reset_release_after_clock");
        
        // Reset again to clean up
        apply_reset();
        check_reset_state("reset_release_final");
    endtask
    
    // Test reset during active operation
    task test_reset_during_operation();
        // Start a line drawing operation
        drive_default_inputs();
        pixel0_x_i = 32'sd0;
        pixel0_y_i = 32'sd0;
        pixel1_x_i = 32'sd100;
        pixel1_y_i = 32'sd50;
        draw_line_i = 1;
        
        // Wait for operation to start
        repeat (3) @(posedge clk_i);
        #1;
        
        // Check that DUT is busy
        if (busy_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_during_operation: DUT not busy before reset"); end
        end
        
        // Apply reset during operation
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_during_operation");
        
        // Verify DUT stays in reset state
        repeat (2) @(posedge clk_i);
        #1;
        check_reset_state("reset_during_operation_after_clocks");
    endtask
    
    // Test reset with all inputs at maximum values
    task test_reset_max_inputs();
        // Drive inputs to maximum values
        pixel0_x_i = 32'sh7FFFFFFF;
        pixel0_y_i = 32'sh7FFFFFFF;
        pixel1_x_i = 32'sh80000000;
        pixel1_y_i = 32'sh80000000;
        draw_line_i = 1;
        read_pixel_i = 1;
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_max_inputs");
    endtask
    
    // Test reset with minimum inputs
    task test_reset_min_inputs();
        // Drive inputs to minimum values
        pixel0_x_i = 32'sh80000000;
        pixel0_y_i = 32'sh80000000;
        pixel1_x_i = 32'sh7FFFFFFF;
        pixel1_y_i = 32'sh7FFFFFFF;
        draw_line_i = 1;
        read_pixel_i = 1;
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_min_inputs");
    endtask
    
    // Test multiple resets
    task test_multiple_resets();
        // Apply multiple resets
        repeat (5) begin
            apply_reset();
            check_reset_state("multiple_resets");
        end
    endtask
    
    // Test reset with draw_line_i and read_pixel_i both high
    task test_reset_with_control_signals();
        // Drive control signals high
        drive_non_default_inputs();
        draw_line_i = 1;
        read_pixel_i = 1;
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_with_control_signals");
        
        // Verify control signals don't affect reset state
        @(posedge clk_i);
        #1;
        check_reset_state("reset_with_control_signals_after_clock");
    endtask
    
    // Test reset with all outputs at non-default values
    task test_reset_outputs_non_default();
        // First, create a state where outputs are non-default
        drive_default_inputs();
        pixel0_x_i = 32'sd10;
        pixel0_y_i = 32'sd20;
        pixel1_x_i = 32'sd30;
        pixel1_y_i = 32'sd40;
        draw_line_i = 1;
        
        // Wait for DUT to process
        repeat (5) @(posedge clk_i);
        #1;
        
        // Check that outputs are non-default
        if (busy_o === 0 && valid_o === 0 && x_major_o === 0 && 
            major_o === 0 && minor_o === 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_outputs_non_default: DUT outputs already at default before reset"); end
        end
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_outputs_non_default");
    endtask
    
    // Main test flow
    initial begin
        // Initialize all inputs
        drive_default_inputs();
        
        // Wait for initial clock
        @(posedge clk_i);
        #1;
        
        // Run all reset tests
        test_reset_active();
        test_reset_release();
        test_reset_during_operation();
        test_reset_max_inputs();
        test_reset_min_inputs();
        test_multiple_resets();
        test_reset_with_control_signals();
        test_reset_outputs_non_default();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WAIT_STATE =====
module tb_REQ_WAIT_STATE;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [point_width-1:-subpixel_width] pixel0_x_i;
    logic signed [point_width-1:-subpixel_width] pixel0_y_i;
    logic signed [point_width-1:-subpixel_width] pixel1_x_i;
    logic signed [point_width-1:-subpixel_width] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic x_major_o;
    logic signed [point_width-1:0] major_o;
    logic signed [point_width-1:0] minor_o;
    logic valid_o;
    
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
    
    // Testbench signals
    logic [point_width-1:0] expected_left_x, expected_left_y;
    logic [point_width-1:0] expected_right_x, expected_right_y;
    logic [point_width-1:0] expected_xdiff, expected_ydiff;
    logic expected_minor_slope_positive;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask
    
    // Task to check wait state behavior
    task check_wait_state();
        // Check idle state
        if (busy_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state"); end
        if (valid_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state"); end
    endtask
    
    // Task to check line preparation
    task check_line_prep(input logic [point_width-1:0] x0, y0, x1, y1);
        logic [point_width-1:0] xdiff, ydiff;
        logic [point_width-1:0] left_x, left_y, right_x, right_y;
        logic minor_slope_positive;
        
        // Calculate expected values
        xdiff = (x0 > x1) ? (x0 - x1) : (x1 - x0);
        ydiff = (y0 > y1) ? (y0 - y1) : (y1 - y0);
        
        // Reorder points based on x-major assumption (leftmost first)
        if (x0 <= x1) begin
            left_x = x0;
            left_y = y0;
            right_x = x1;
            right_y = y1;
        end else begin
            left_x = x1;
            left_y = y1;
            right_x = x0;
            right_y = y0;
        end
        
        // Determine minor slope direction (for x-major case)
        minor_slope_positive = (right_y >= left_y) ? 1 : 0;
        
        // Check busy_o
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i"); end
        
        // Check valid_o cleared
        if (valid_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in line_prep_state"); end
        
        // Check major_o/minor_o should be 0 in prep state
        if (major_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o should be 0 in line_prep_state"); end
        if (minor_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o should be 0 in line_prep_state"); end
    endtask
    
    // Task to run a test scenario
    task run_test(input logic [point_width-1:0] x0, y0, x1, y1, input string test_name);
        logic [point_width-1:0] xdiff, ydiff;
        logic [point_width-1:0] left_x, left_y, right_x, right_y;
        logic minor_slope_positive;
        
        $display("Running test: %s", test_name);
        
        // Reset DUT
        reset_dut();
        
        // Check wait state
        check_wait_state();
        
        // Apply inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        
        // Assert draw_line_i
        @(negedge clk_i);
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        
        // Check line preparation
        check_line_prep(x0, y0, x1, y1);
        
        // Wait for next state transition
        @(posedge clk_i);
        #1;
        
        // Check that we're still in prep state (should stay for one more cycle)
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should remain 1"); end
        
        // Wait for line_state
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to line_state (busy should still be 1)
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 in line_state"); end
        
        // Wait for raster_state
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to raster_state
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 in raster_state"); end
        
        // Check that valid_o is set in raster_state
        if (valid_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 1 in raster_state"); end
        
        // Check first pixel output - should be the leftmost point
        // Determine expected first pixel based on x-major or y-major
        // For x-major: major = x, minor = y
        // For y-major: major = y, minor = x
        // The first pixel should be the leftmost (or bottommost) point
        if (x0 <= x1) begin
            left_x = x0;
            left_y = y0;
        end else begin
            left_x = x1;
            left_y = y1;
        end
        
        // Check that the first pixel matches the leftmost point
        // We can't directly check x_major_o, but we can check the output
        // The first pixel should be the leftmost point regardless of major axis
        if (major_o !== left_x && major_o !== left_y)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch in %s: expected %0d or %0d, got %0d", test_name, left_x, left_y, major_o); end
        if (minor_o !== left_x && minor_o !== left_y)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch in %s: expected %0d or %0d, got %0d", test_name, left_x, left_y, minor_o); end
        
        // Wait for line to complete
        while (busy_o === 1) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check that we're back in wait_state
        check_wait_state();
        
        $display("Test %s passed", test_name);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        
        // Wait for reset
        @(posedge clk_i);
        #1;
        
        // Test 1: draw_started - basic line drawing
        run_test(16'sd0, 16'sd0, 16'sd10, 16'sd5, "draw_started");
        
        // Test 2: x_reversed - x1 < x0
        run_test(16'sd10, 16'sd0, 16'sd0, 16'sd5, "x_reversed");
        
        // Test 3: x_normal - x0 < x1
        run_test(16'sd0, 16'sd0, 16'sd10, 16'sd5, "x_normal");
        
        // Test 4: y_reversed - y1 < y0
        run_test(16'sd0, 16'sd10, 16'sd5, 16'sd0, "y_reversed");
        
        // Test 5: y_normal - y0 < y1
        run_test(16'sd0, 16'sd0, 16'sd5, 16'sd10, "y_normal");
        
        // Test 6: horizontal_line - y0 == y1
        run_test(16'sd0, 16'sd5, 16'sd10, 16'sd5, "horizontal_line");
        
        // Test 7: vertical_line - x0 == x1
        run_test(16'sd5, 16'sd0, 16'sd5, 16'sd10, "vertical_line");
        
        // Test 8: single_point - x0 == x1 && y0 == y1
        run_test(16'sd5, 16'sd5, 16'sd5, 16'sd5, "single_point");
        
        // All tests passed
        $display("PASS: [REQ_WAIT_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_LINE_PREP =====
module tb_REQ_LINE_PREP;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;
    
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
        .valid_o(valid_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .x_major_o(x_major_o)
    );
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test control
    integer test_num;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            @(negedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
        end
    endtask
    
    // Task to start line drawing and wait for line_prep_state
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            // Wait for busy_o to assert, indicating line drawing started
            wait(busy_o === 1);
            // Wait for line_prep_state to be entered
            wait(dut.state === dut.line_prep_state);
            // Wait one clock cycle for line_prep_state to complete
            @(negedge clk_i);
        end
    endtask
    
    // Task to check x_major_o and internal state after line_prep
    task check_line_prep;
        input expected_x_major;
        input [point_width-1:0] expected_delta_major;
        input [point_width-1:0] expected_delta_minor;
        input [31:0] test_desc;
        begin
            // Check x_major_o
            if (x_major_o !== expected_x_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: x_major_o = %0b, expected %0b", 
                       test_desc, x_major_o, expected_x_major); end
            end
            
            // Check internal signals via hierarchical reference
            if (dut.delta_major !== expected_delta_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: delta_major = %0d, expected %0d", 
                       test_desc, dut.delta_major, expected_delta_major); end
            end
            
            if (dut.delta_minor !== expected_delta_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: delta_minor = %0d, expected %0d", 
                       test_desc, dut.delta_minor, expected_delta_minor); end
            end
            
            // Check state transition to line_state
            if (dut.state !== dut.line_state) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: state = %0d, expected line_state (%0d)", 
                       test_desc, dut.state, dut.line_state); end
            end
        end
    endtask
    
    // Test 1: x_major_selected - |xdiff| > |ydiff|
    task test_x_major;
        begin
            test_num = 1;
            reset_dut();
            // x0=0, y0=0, x1=10, y1=5 -> xdiff=10, ydiff=5, x_major
            start_line(0, 0, 10, 5);
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_selected) passed", test_num);
        end
    endtask
    
    // Test 2: y_major_selected - |ydiff| > |xdiff|
    task test_y_major;
        begin
            test_num = 2;
            reset_dut();
            // x0=0, y0=0, x1=5, y1=10 -> xdiff=5, ydiff=10, y_major
            start_line(0, 0, 5, 10);
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_selected) passed", test_num);
        end
    endtask
    
    // Test 3: equal_axis_deltas - |xdiff| == |ydiff|
    task test_equal_axis;
        begin
            test_num = 3;
            reset_dut();
            // x0=0, y0=0, x1=5, y1=5 -> xdiff=5, ydiff=5, y_major (per spec: otherwise)
            start_line(0, 0, 5, 5);
            check_line_prep(0, 5, 5, test_num);
            $display("Test %0d (equal_axis_deltas) passed", test_num);
        end
    endtask
    
    // Test 4: x_major with negative deltas
    task test_x_major_negative;
        begin
            test_num = 4;
            reset_dut();
            // x0=10, y0=5, x1=0, y1=0 -> xdiff=10, ydiff=5, x_major
            start_line(10, 5, 0, 0);
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_negative) passed", test_num);
        end
    endtask
    
    // Test 5: y_major with negative deltas
    task test_y_major_negative;
        begin
            test_num = 5;
            reset_dut();
            // x0=5, y0=10, x1=0, y1=0 -> xdiff=5, ydiff=10, y_major
            start_line(5, 10, 0, 0);
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_negative) passed", test_num);
        end
    endtask
    
    // Test 6: x_major with mixed signs
    task test_x_major_mixed;
        begin
            test_num = 6;
            reset_dut();
            // x0=-5, y0=3, x1=5, y1=-2 -> xdiff=10, ydiff=5, x_major
            start_line(-5, 3, 5, -2);
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_mixed) passed", test_num);
        end
    endtask
    
    // Test 7: y_major with mixed signs
    task test_y_major_mixed;
        begin
            test_num = 7;
            reset_dut();
            // x0=3, y0=-5, x1=-2, y1=5 -> xdiff=5, ydiff=10, y_major
            start_line(3, -5, -2, 5);
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_mixed) passed", test_num);
        end
    endtask
    
    // Test 8: x_major with large values
    task test_x_major_large;
        begin
            test_num = 8;
            reset_dut();
            // x0=0, y0=0, x1=100, y1=50 -> xdiff=100, ydiff=50, x_major
            start_line(0, 0, 100, 50);
            check_line_prep(1, 100, 50, test_num);
            $display("Test %0d (x_major_large) passed", test_num);
        end
    endtask
    
    // Test 9: y_major with large values
    task test_y_major_large;
        begin
            test_num = 9;
            reset_dut();
            // x0=0, y0=0, x1=50, y1=100 -> xdiff=50, ydiff=100, y_major
            start_line(0, 0, 50, 100);
            check_line_prep(0, 100, 50, test_num);
            $display("Test %0d (y_major_large) passed", test_num);
        end
    endtask
    
    // Test 10: x_major with subpixel values
    task test_x_major_subpixel;
        begin
            test_num = 10;
            reset_dut();
            // x0=0.5, y0=0.25, x1=10.5, y1=5.25 -> xdiff=10, ydiff=5, x_major
            start_line(16'h8000, 16'h4000, 16'hA8000, 16'h54000);
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_subpixel) passed", test_num);
        end
    endtask
    
    // Test 11: y_major with subpixel values
    task test_y_major_subpixel;
        begin
            test_num = 11;
            reset_dut();
            // x0=0.25, y0=0.5, x1=5.25, y1=10.5 -> xdiff=5, ydiff=10, y_major
            start_line(16'h4000, 16'h8000, 16'h54000, 16'hA8000);
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_subpixel) passed", test_num);
        end
    endtask
    
    // Test 12: equal_axis with negative values
    task test_equal_axis_negative;
        begin
            test_num = 12;
            reset_dut();
            // x0=-5, y0=-5, x1=0, y1=0 -> xdiff=5, ydiff=5, y_major (per spec: otherwise)
            start_line(-5, -5, 0, 0);
            check_line_prep(0, 5, 5, test_num);
            $display("Test %0d (equal_axis_negative) passed", test_num);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_LINE_PREP tests...");
        
        test_x_major();
        test_y_major();
        test_equal_axis();
        test_x_major_negative();
        test_y_major_negative();
        test_x_major_mixed();
        test_y_major_mixed();
        test_x_major_large();
        test_y_major_large();
        test_x_major_subpixel();
        test_y_major_subpixel();
        test_equal_axis_negative();
        
        $display("PASS: [REQ_LINE_PREP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_LINE_STATE_INIT =====
module tb_REQ_LINE_STATE_INIT;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;
    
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
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test variables
    integer test_num;
    
    // Task to check line_state outputs
    task check_line_state;
        input [31:0] test_id;
        input expected_x_major_in;
        input signed [point_width-1:0] exp_major;
        input signed [point_width-1:0] exp_minor;
        input signed [point_width-1:0] exp_goal;
        input exp_valid;
        input exp_busy;
        begin
            // Sample outputs after line_state is entered
            #1;
            if (x_major_o !== expected_x_major_in) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: x_major_o mismatch. Expected %0b, got %0b", 
                       test_id, expected_x_major_in, x_major_o); end
            end
            if (major_o !== exp_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: major_o mismatch. Expected %0d, got %0d", 
                       test_id, exp_major, major_o); end
            end
            if (minor_o !== exp_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: minor_o mismatch. Expected %0d, got %0d", 
                       test_id, exp_minor, minor_o); end
            end
            if (busy_o !== exp_busy) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: busy_o mismatch. Expected %0b, got %0b", 
                       test_id, exp_busy, busy_o); end
            end
            if (valid_o !== exp_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: valid_o mismatch. Expected %0b, got %0b", 
                       test_id, exp_valid, valid_o); end
            end
            // Check transition to raster_state
            @(posedge clk_i);
            #1;
            if (busy_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: Module did not transition to raster_state", test_id); end
            end
        end
    endtask
    
    // Task to setup and trigger line drawing
    task setup_and_draw;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            // Setup inputs
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            draw_line_i = 1'b1;
            read_pixel_i = 1'b0;
            // Wait for clock edge
            @(posedge clk_i);
            #1;
            draw_line_i = 1'b0;
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1'b1;
            @(posedge clk_i);
            #1;
            rst_i = 1'b0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 1: x_major_init - X major axis, left pixel inside screen
    task test_x_major_inside;
        begin
            test_num = 1;
            $display("Running Test %0d: x_major_init with left_inside", test_num);
            
            reset_dut;
            
            // Setup: Line from (2.5, 1.5) to (10.5, 5.5)
            // X major since |dx| > |dy|
            setup_and_draw(2.5, 1.5, 10.5, 5.5);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, 16'sd2, 16'sd1, 16'sd10, 1'b1, 1'b1);
        end
    endtask
    
    // Test 2: x_major_init - X major axis, left pixel outside screen
    task test_x_major_outside;
        begin
            test_num = 2;
            $display("Running Test %0d: x_major_init with left_outside", test_num);
            
            reset_dut;
            
            // Setup: Line from (-5.5, 1.5) to (10.5, 5.5)
            // X major since |dx| > |dy|
            setup_and_draw(-5.5, 1.5, 10.5, 5.5);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, -16'sd6, 16'sd1, 16'sd10, 1'b0, 1'b1);
        end
    endtask
    
    // Test 3: y_major_init - Y major axis, left pixel inside screen
    task test_y_major_inside;
        begin
            test_num = 3;
            $display("Running Test %0d: y_major_init with left_inside", test_num);
            
            reset_dut;
            
            // Setup: Line from (1.5, 2.5) to (5.5, 10.5)
            // Y major since |dy| > |dx|
            setup_and_draw(1.5, 2.5, 5.5, 10.5);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, 16'sd2, 16'sd1, 16'sd10, 1'b1, 1'b1);
        end
    endtask
    
    // Test 4: y_major_init - Y major axis, left pixel outside screen
    task test_y_major_outside;
        begin
            test_num = 4;
            $display("Running Test %0d: y_major_init with left_outside", test_num);
            
            reset_dut;
            
            // Setup: Line from (1.5, -5.5) to (5.5, 10.5)
            // Y major since |dy| > |dx|
            setup_and_draw(1.5, -5.5, 5.5, 10.5);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, -16'sd6, 16'sd1, 16'sd10, 1'b0, 1'b1);
        end
    endtask
    
    // Test 5: Edge case - x_major with negative coordinates
    task test_x_major_negative;
        begin
            test_num = 5;
            $display("Running Test %0d: x_major_init with negative coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (-10.5, -5.5) to (-2.5, -1.5)
            // X major since |dx| > |dy|
            setup_and_draw(-10.5, -5.5, -2.5, -1.5);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, -16'sd11, -16'sd6, -16'sd3, 1'b0, 1'b1);
        end
    endtask
    
    // Test 6: Edge case - y_major with negative coordinates
    task test_y_major_negative;
        begin
            test_num = 6;
            $display("Running Test %0d: y_major_init with negative coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (-5.5, -10.5) to (-1.5, -2.5)
            // Y major since |dy| > |dx|
            setup_and_draw(-5.5, -10.5, -1.5, -2.5);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, -16'sd11, -16'sd6, -16'sd3, 1'b0, 1'b1);
        end
    endtask
    
    // Test 7: Edge case - x_major with zero coordinates
    task test_x_major_zero;
        begin
            test_num = 7;
            $display("Running Test %0d: x_major_init with zero coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (0.0, 0.0) to (5.0, 2.0)
            // X major since |dx| > |dy|
            setup_and_draw(0.0, 0.0, 5.0, 2.0);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, 16'sd0, 16'sd0, 16'sd5, 1'b1, 1'b1);
        end
    endtask
    
    // Test 8: Edge case - y_major with zero coordinates
    task test_y_major_zero;
        begin
            test_num = 8;
            $display("Running Test %0d: y_major_init with zero coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (0.0, 0.0) to (2.0, 5.0)
            // Y major since |dy| > |dx|
            setup_and_draw(0.0, 0.0, 2.0, 5.0);
            
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, 16'sd0, 16'sd0, 16'sd5, 1'b1, 1'b1);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        rst_i = 0;
        
        // Wait for reset
        @(posedge clk_i);
        #1;
        
        // Run all tests
        test_x_major_inside;
        test_x_major_outside;
        test_y_major_inside;
        test_y_major_outside;
        test_x_major_negative;
        test_y_major_negative;
        test_x_major_zero;
        test_y_major_zero;
        
        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_RASTER_VALIDITY =====
module tb_REQ_RASTER_VALIDITY;
    reg __req_done = 1'b0;
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;
    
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
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test state tracking
    integer test_count;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to wait for DUT to enter raster_state
    task wait_for_raster;
        begin
            // Wait for busy_o to be asserted
            wait(busy_o === 1);
            // Wait additional cycles for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to start a line
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            @(posedge clk_i);
            #1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            // Wait for DUT to reach raster_state
            wait_for_raster();
        end
    endtask
    
    // Task to check valid_o behavior
    task check_valid;
        input expected_valid;
        input [127:0] scenario_name;
        begin
            if (valid_o !== expected_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %0s: expected valid_o=%0b, got %0b", 
                       scenario_name, expected_valid, valid_o); end
            end
        end
    endtask
    
    // Task to apply read_pixel and check
    task apply_read_and_check;
        input read_value;
        input expected_valid;
        input [127:0] scenario_name;
        begin
            read_pixel_i = read_value;
            @(posedge clk_i);
            #1;
            check_valid(expected_valid, scenario_name);
        end
    endtask
    
    // Test 1: read_inside - read requested, point inside screen
    task test_read_inside;
        begin
            reset_dut();
            // Start a simple horizontal line from (0,0) to (10,0)
            start_line(0, 0, 10, 0);
            
            // Should be in raster_state now
            // First point should be valid
            check_valid(1, "read_inside_initial");
            
            // Apply read with point inside screen
            apply_read_and_check(1, 1, "read_inside_with_read");
            
            // Continue reading
            apply_read_and_check(1, 1, "read_inside_continue");
        end
    endtask
    
    // Test 2: read_outside - read requested, point outside screen
    task test_read_outside;
        begin
            reset_dut();
            // Start a line that goes outside screen bounds
            start_line(0, 0, 20, 0);
            
            // Read through all points until we go outside
            // First few points should be valid
            check_valid(1, "read_outside_initial");
            
            // Read through points until outside screen
            repeat(15) begin
                apply_read_and_check(1, 1, "read_outside_inside");
            end
            
            // Now should be outside screen
            apply_read_and_check(1, 0, "read_outside_outside");
        end
    endtask
    
    // Test 3: prev_outside - previous point was outside, current inside
    task test_prev_outside;
        begin
            reset_dut();
            // Start a line that goes outside
            start_line(0, 0, 20, 0);
            
            // Read until outside
            repeat(15) begin
                apply_read_and_check(1, 1, "prev_outside_inside");
            end
            apply_read_and_check(1, 0, "prev_outside_outside");
            
            // Now read without read_pixel to test prev_outside behavior
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            // Should still be outside
            check_valid(0, "prev_outside_no_read");
            
            // Now read again - should still be outside
            apply_read_and_check(1, 0, "prev_outside_read_again");
        end
    endtask
    
    // Test 4: prev_inside - previous point was inside, current inside
    task test_prev_inside;
        begin
            reset_dut();
            // Simple line entirely inside screen
            start_line(0, 0, 5, 0);
            
            // First point valid
            check_valid(1, "prev_inside_initial");
            
            // Read without read_pixel - should still be valid
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_valid(1, "prev_inside_no_read");
            
            // Read with read_pixel - should be valid
            apply_read_and_check(1, 1, "prev_inside_with_read");
        end
    endtask
    
    // Test 5: read_not_requested - no read requested
    task test_read_not_requested;
        begin
            reset_dut();
            // Simple line
            start_line(0, 0, 5, 0);
            
            // First point valid
            check_valid(1, "read_not_requested_initial");
            
            // No read requested, point inside
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_valid(1, "read_not_requested_inside");
            
            // No read requested, point outside
            // Start a line that goes outside
            reset_dut();
            start_line(0, 0, 20, 0);
            
            // Read until outside
            repeat(15) begin
                apply_read_and_check(1, 1, "read_not_requested_inside2");
            end
            apply_read_and_check(1, 0, "read_not_requested_outside");
            
            // No read, still outside
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_valid(0, "read_not_requested_outside_no_read");
        end
    endtask
    
    // Test 6: previously_outside_screen flag update
    task test_prev_outside_flag;
        begin
            reset_dut();
            // Test that previously_outside_screen updates correctly
            // Line that goes outside
            start_line(0, 0, 20, 0);
            
            // Read until outside
            repeat(15) begin
                apply_read_and_check(1, 1, "prev_flag_inside");
            end
            apply_read_and_check(1, 0, "prev_flag_outside");
            
            // Now read again - should still be outside
            apply_read_and_check(1, 0, "prev_flag_outside2");
            
            // Now start a new line that's inside
            reset_dut();
            start_line(0, 0, 5, 0);
            
            // Should be valid immediately
            check_valid(1, "prev_flag_new_line");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_read_inside();
        test_count = test_count + 1;
        
        test_read_outside();
        test_count = test_count + 1;
        
        test_prev_outside();
        test_count = test_count + 1;
        
        test_prev_inside();
        test_count = test_count + 1;
        
        test_read_not_requested();
        test_count = test_count + 1;
        
        test_prev_outside_flag();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_RASTER_VALIDITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_POS_SLOPE =====
module tb_REQ_RASTER_STEP_POS_SLOPE;
    reg __req_done = 1'b0;
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;
    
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
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test state
    integer test_num;
    integer pixel_count;
    integer timeout_count;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg [point_width-1:0] expected_eps;
    reg [point_width-1:0] expected_delta_major;
    reg [point_width-1:0] expected_delta_minor;
    reg expected_x_major;
    reg expected_minor_slope_positive;
    reg [point_width-1:0] expected_major_goal;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to start line drawing
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to wait for valid output with timeout
    task wait_for_valid;
        begin
            timeout_count = 0;
            while (!valid_o) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for valid_o"); end
                end
            end
        end
    endtask
    
    // Task to read next pixel with proper handshake
    task read_next_pixel;
        begin
            read_pixel_i = 1;
            // Wait for valid to be asserted
            timeout_count = 0;
            while (!valid_o) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for valid_o during read"); end
                end
            end
            // Sample the output
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask
    
    // Task to check x-major positive slope with minor increment
    task check_pos_slope_x_major_inc_minor;
        begin
            // Line from (0,0) to (5,3) - positive slope, x-major
            reset_dut();
            start_line(0, 0, 5, 3);
            
            // Wait for busy to be asserted
            timeout_count = 0;
            while (!busy_o) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for busy_o"); end
                end
            end
            
            // Check x_major_o
            if (x_major_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not set for x-major line"); end
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o); end
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 3;
            expected_major_goal = 5;
            
            pixel_count = 0;
            while (expected_major < expected_major_goal) begin
                read_next_pixel();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor); end
                end
                pixel_count = pixel_count + 1;
            end
            
            // Check final pixel
            read_next_pixel();
            if (major_o !== 5 || minor_o !== 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o); end
            end
        end
    endtask
    
    // Task to check x-major positive slope without minor increment
    task check_pos_slope_x_major_no_inc_minor;
        begin
            // Line from (0,0) to (5,1) - positive slope, x-major
            reset_dut();
            start_line(0, 0, 5, 1);
            
            // Wait for busy to be asserted
            timeout_count = 0;
            while (!busy_o) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for busy_o"); end
                end
            end
            
            // Check x_major_o
            if (x_major_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not set for x-major line"); end
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o); end
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 1;
            expected_major_goal = 5;
            
            pixel_count = 0;
            while (expected_major < expected_major_goal) begin
                read_next_pixel();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor); end
                end
                pixel_count = pixel_count + 1;
            end
            
            // Check final pixel
            read_next_pixel();
            if (major_o !== 5 || minor_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,1)", major_o, minor_o); end
            end
        end
    endtask
    
    // Task to check y-major positive slope with minor increment
    task check_pos_slope_y_major_inc_minor;
        begin
            // Line from (0,0) to (3,5) - positive slope, y-major
            reset_dut();
            start_line(0, 0, 3, 5);
            
            // Wait for busy to be asserted
            timeout_count = 0;
            while (!busy_o) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for busy_o"); end
                end
            end
            
            // Check x_major_o
            if (x_major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not cleared for y-major line"); end
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o); end
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 3;
            expected_major_goal = 5;
            
            pixel_count = 0;
            while (expected_major < expected_major_goal) begin
                read_next_pixel();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor); end
                end
                pixel_count = pixel_count + 1;
            end
            
            // Check final pixel
            read_next_pixel();
            if (major_o !== 5 || minor_o !== 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o); end
            end
        end
    endtask
    
    // Task to check y-major positive slope without minor increment
    task check_pos_slope_y_major_no_inc_minor;
        begin
            // Line from (0,0) to (1,5) - positive slope, y-major
            reset_dut();
            start_line(0, 0, 1, 5);
            
            // Wait for busy to be asserted
            timeout_count = 0;
            while (!busy_o) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for busy_o"); end
                end
            end
            
            // Check x_major_o
            if (x_major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not cleared for y-major line"); end
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o); end
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 1;
            expected_major_goal = 5;
            
            pixel_count = 0;
            while (expected_major < expected_major_goal) begin
                read_next_pixel();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor); end
                end
                pixel_count = pixel_count + 1;
            end
            
            // Check final pixel
            read_next_pixel();
            if (major_o !== 5 || minor_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,1)", major_o, minor_o); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Test 1: x-major positive slope with minor increment
        test_num = 1;
        check_pos_slope_x_major_inc_minor();
        
        // Test 2: x-major positive slope without minor increment
        test_num = 2;
        check_pos_slope_x_major_no_inc_minor();
        
        // Test 3: y-major positive slope with minor increment
        test_num = 3;
        check_pos_slope_y_major_inc_minor();
        
        // Test 4: y-major positive slope without minor increment
        test_num = 4;
        check_pos_slope_y_major_no_inc_minor();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_RASTER_STEP_NEG_SLOPE =====
module tb_REQ_RASTER_STEP_NEG_SLOPE;
    reg __req_done = 1'b0;
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;
    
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
    
    // Testbench variables
    integer test_num;
    integer pixel_count;
    integer expected_major;
    integer expected_minor;
    integer expected_eps;
    integer delta_major;
    integer delta_minor;
    integer major_goal;
    integer major_dir;
    integer minor_dir;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to start line drawing
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            @(posedge clk_i);
            #1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to read next pixel with proper timing
    task read_next_pixel;
        begin
            @(posedge clk_i);
            #1;
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Wait for DUT to process the read and update outputs
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check pixel output
    task check_pixel;
        input integer exp_major;
        input integer exp_minor;
        input integer exp_valid;
        input string scenario;
        begin
            if (valid_o !== exp_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: valid_o mismatch. Expected %0d, got %0d", scenario, exp_valid, valid_o); end
            end
            if (exp_valid) begin
                if (major_o !== exp_major) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: major_o mismatch. Expected %0d, got %0d", scenario, exp_major, major_o); end
                end
                if (minor_o !== exp_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: minor_o mismatch. Expected %0d, got %0d", scenario, exp_minor, minor_o); end
                end
            end
        end
    endtask
    
    // Task to verify y-major negative slope line
    task test_neg_slope_y_major;
        begin
            // Line from (5, 10) to (2, 2) - y-major, negative slope
            reset_dut();
            start_line(5, 10, 2, 2);
            
            // Wait for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
            
            // Check x_major_o should be 0 (y-major)
            if (x_major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: x_major_o should be 0 for y-major line"); end
            end
            
            // Check first pixel (start point)
            check_pixel(5, 10, 1, "neg_slope_y_major");
            
            // Initialize expected values
            expected_major = 10; // y coordinate
            expected_minor = 5;  // x coordinate
            expected_eps = 0;
            delta_major = 8;
            delta_minor = 3;
            major_goal = 2;
            major_dir = -1; // y decreases
            minor_dir = -1; // x decreases
            
            // Read pixels until line complete
            pixel_count = 0;
            while (expected_major != major_goal) begin
                read_next_pixel();
                pixel_count++;
                
                // Calculate expected next pixel
                expected_eps = expected_eps + delta_minor;
                if (expected_eps >= delta_major) begin
                    expected_eps = expected_eps - delta_major;
                    expected_minor = expected_minor + minor_dir;
                end
                expected_major = expected_major + major_dir;
                
                // Check pixel
                check_pixel(expected_major, expected_minor, 1, "neg_slope_y_major");
            end
            
            // Read final pixel
            read_next_pixel();
            check_pixel(expected_major, expected_minor, 1, "neg_slope_y_major");
            
            // Check busy_o is deasserted
            if (busy_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: busy_o should be 0 after line complete"); end
            end
        end
    endtask
    
    // Task to verify x-major negative slope line
    task test_neg_slope_x_major;
        begin
            // Line from (2, 10) to (10, 2) - x-major, negative slope
            reset_dut();
            start_line(2, 10, 10, 2);
            
            // Wait for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
            
            // Check x_major_o should be 1 (x-major)
            if (x_major_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: x_major_o should be 1 for x-major line"); end
            end
            
            // Check first pixel (start point)
            check_pixel(2, 10, 1, "neg_slope_x_major");
            
            // Initialize expected values
            expected_major = 2;  // x coordinate
            expected_minor = 10; // y coordinate
            expected_eps = 0;
            delta_major = 8;
            delta_minor = 8;
            major_goal = 10;
            major_dir = 1;  // x increases
            minor_dir = -1; // y decreases
            
            // Read pixels until line complete
            pixel_count = 0;
            while (expected_major != major_goal) begin
                read_next_pixel();
                pixel_count++;
                
                // Calculate expected next pixel
                expected_eps = expected_eps + delta_minor;
                if (expected_eps >= delta_major) begin
                    expected_eps = expected_eps - delta_major;
                    expected_minor = expected_minor + minor_dir;
                end
                expected_major = expected_major + major_dir;
                
                // Check pixel
                check_pixel(expected_major, expected_minor, 1, "neg_slope_x_major");
            end
            
            // Read final pixel
            read_next_pixel();
            check_pixel(expected_major, expected_minor, 1, "neg_slope_x_major");
            
            // Check busy_o is deasserted
            if (busy_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: busy_o should be 0 after line complete"); end
            end
        end
    endtask
    
    // Task to verify negative slope with minor increment
    task test_neg_slope_inc_minor;
        begin
            // Line from (0, 10) to (10, 0) - x-major, negative slope
            reset_dut();
            start_line(0, 10, 10, 0);
            
            // Wait for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
            
            // Check first pixel
            check_pixel(0, 10, 1, "neg_slope_inc_minor");
            
            // Initialize expected values
            expected_major = 0;
            expected_minor = 10;
            expected_eps = 0;
            delta_major = 10;
            delta_minor = 10;
            major_goal = 10;
            major_dir = 1;
            minor_dir = -1;
            
            // Read pixels until line complete
            pixel_count = 0;
            while (expected_major != major_goal) begin
                read_next_pixel();
                pixel_count++;
                
                // Calculate expected next pixel
                expected_eps = expected_eps + delta_minor;
                if (expected_eps >= delta_major) begin
                    expected_eps = expected_eps - delta_major;
                    expected_minor = expected_minor + minor_dir;
                end
                expected_major = expected_major + major_dir;
                
                // Check pixel
                check_pixel(expected_major, expected_minor, 1, "neg_slope_inc_minor");
            end
            
            // Read final pixel
            read_next_pixel();
            check_pixel(expected_major, expected_minor, 1, "neg_slope_inc_minor");
        end
    endtask
    
    // Task to verify negative slope without minor increment
    task test_neg_slope_no_inc_minor;
        begin
            // Line from (0, 10) to (10, 8) - x-major, negative slope
            reset_dut();
            start_line(0, 10, 10, 8);
            
            // Wait for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
            
            // Check first pixel
            check_pixel(0, 10, 1, "neg_slope_no_inc_minor");
            
            // Initialize expected values
            expected_major = 0;
            expected_minor = 10;
            expected_eps = 0;
            delta_major = 10;
            delta_minor = 2;
            major_goal = 10;
            major_dir = 1;
            minor_dir = -1;
            
            // Read pixels until line complete
            pixel_count = 0;
            while (expected_major != major_goal) begin
                read_next_pixel();
                pixel_count++;
                
                // Calculate expected next pixel
                expected_eps = expected_eps + delta_minor;
                if (expected_eps >= delta_major) begin
                    expected_eps = expected_eps - delta_major;
                    expected_minor = expected_minor + minor_dir;
                end
                expected_major = expected_major + major_dir;
                
                // Check pixel
                check_pixel(expected_major, expected_minor, 1, "neg_slope_no_inc_minor");
            end
            
            // Read final pixel
            read_next_pixel();
            check_pixel(expected_major, expected_minor, 1, "neg_slope_no_inc_minor");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all test scenarios
        test_neg_slope_y_major();
        test_num++;
        $display("Completed test %0d: neg_slope_y_major", test_num);
        
        test_neg_slope_x_major();
        test_num++;
        $display("Completed test %0d: neg_slope_x_major", test_num);
        
        test_neg_slope_inc_minor();
        test_num++;
        $display("Completed test %0d: neg_slope_inc_minor", test_num);
        
        test_neg_slope_no_inc_minor();
        test_num++;
        $display("Completed test %0d: neg_slope_no_inc_minor", test_num);
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;
    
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
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test control
    integer test_count;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to start a line draw
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            @(posedge clk_i);
            #1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to wait for busy to assert
    task wait_for_busy;
        integer i;
        reg found_busy;
        begin
            found_busy = 0;
            // Wait up to 10 clocks for busy
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_i);
                #1;
                if (busy_o) begin
                    found_busy = 1;
                    i = 10; // exit loop
                end
            end
            if (!found_busy) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not assert busy_o after draw_line_i"); end
            end
        end
    endtask
    
    // Task to read all pixels until line complete
    task read_all_pixels;
        integer max_iterations;
        integer iter;
        begin
            max_iterations = 1000; // safety bound
            iter = 0;
            // Read pixels until busy deasserts
            while (busy_o && iter < max_iterations) begin
                @(posedge clk_i);
                #1;
                if (valid_o) begin
                    read_pixel_i = 1;
                    @(posedge clk_i);
                    #1;
                    read_pixel_i = 0;
                end
                iter = iter + 1;
            end
            if (iter >= max_iterations) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for line completion"); end
            end
        end
    endtask
    
    // Task to wait for line completion without reading
    task wait_for_completion_no_read;
        input integer max_wait;
        integer i;
        reg found_done;
        begin
            found_done = 0;
            for (i = 0; i < max_wait; i = i + 1) begin
                @(posedge clk_i);
                #1;
                if (!busy_o) begin
                    found_done = 1;
                    i = max_wait; // exit loop
                end
            end
            if (!found_done) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after line completion without reads"); end
            end
        end
    endtask
    
    // Test 1: line_complete - normal line completion with reads
    task test_line_complete;
        begin
            $display("Starting test_line_complete");
            reset_dut();
            
            // Draw a simple horizontal line from (0,0) to (10,0)
            start_line(0, 0, 10, 0);
            wait_for_busy();
            
            // Read all pixels until line completes
            read_all_pixels();
            
            // Check that busy is deasserted and valid is cleared
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after line completion"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after line completion"); end
            end
            
            // Check that DUT returns to wait state by starting new line
            start_line(0, 0, 5, 0);
            wait_for_busy();
            read_all_pixels();
            
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not return to wait_state after line completion"); end
            end
            
            $display("test_line_complete passed");
        end
    endtask
    
    // Test 2: line_complete_no_read - line completes without reading all pixels
    task test_line_complete_no_read;
        begin
            $display("Starting test_line_complete_no_read");
            reset_dut();
            
            // Draw a vertical line from (0,0) to (0,5)
            start_line(0, 0, 0, 5);
            wait_for_busy();
            
            // Wait for line to complete without reading all pixels
            wait_for_completion_no_read(20);
            
            // Check that busy is deasserted
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after line completion without reads"); end
            end
            
            // Check that valid is cleared
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after line completion without reads"); end
            end
            
            // Check that DUT returns to wait state
            start_line(0, 0, 3, 0);
            wait_for_busy();
            read_all_pixels();
            
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not return to wait_state after line completion without reads"); end
            end
            
            $display("test_line_complete_no_read passed");
        end
    endtask
    
    // Test 3: line_complete - diagonal line with negative slope
    task test_diagonal_line;
        begin
            $display("Starting test_diagonal_line");
            reset_dut();
            
            // Draw a diagonal line from (0,0) to (5,5)
            start_line(0, 0, 5, 5);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after diagonal line completion"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after diagonal line completion"); end
            end
            
            $display("test_diagonal_line passed");
        end
    endtask
    
    // Test 4: line_complete - line with negative slope
    task test_negative_slope;
        begin
            $display("Starting test_negative_slope");
            reset_dut();
            
            // Draw a line with negative slope from (0,5) to (5,0)
            start_line(0, 5, 5, 0);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after negative slope line completion"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after negative slope line completion"); end
            end
            
            $display("test_negative_slope passed");
        end
    endtask
    
    // Test 5: line_complete - single pixel line
    task test_single_pixel;
        begin
            $display("Starting test_single_pixel");
            reset_dut();
            
            // Draw a single pixel line from (3,3) to (3,3)
            start_line(3, 3, 3, 3);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after single pixel line completion"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after single pixel line completion"); end
            end
            
            $display("test_single_pixel passed");
        end
    endtask
    
    // Test 6: line_complete_no_read - single pixel line without reads
    task test_single_pixel_no_read;
        begin
            $display("Starting test_single_pixel_no_read");
            reset_dut();
            
            // Draw a single pixel line from (2,2) to (2,2)
            start_line(2, 2, 2, 2);
            wait_for_busy();
            
            // Wait for completion without reading
            wait_for_completion_no_read(10);
            
            // Check completion
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after single pixel line completion without reads"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after single pixel line completion without reads"); end
            end
            
            $display("test_single_pixel_no_read passed");
        end
    endtask
    
    // Test 7: line_complete - long line to ensure proper termination
    task test_long_line;
        begin
            $display("Starting test_long_line");
            reset_dut();
            
            // Draw a long line from (0,0) to (100,50)
            start_line(0, 0, 100, 50);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after long line completion"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after long line completion"); end
            end
            
            $display("test_long_line passed");
        end
    endtask
    
    // Test 8: line_complete_no_read - long line without reads
    task test_long_line_no_read;
        begin
            $display("Starting test_long_line_no_read");
            reset_dut();
            
            // Draw a long line from (0,0) to (50,100)
            start_line(0, 0, 50, 100);
            wait_for_busy();
            
            // Wait for completion without reading
            wait_for_completion_no_read(200);
            
            // Check completion
            if (busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after long line completion without reads"); end
            end
            if (valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after long line completion without reads"); end
            end
            
            $display("test_long_line_no_read passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_line_complete();
        test_count = test_count + 1;
        
        test_line_complete_no_read();
        test_count = test_count + 1;
        
        test_diagonal_line();
        test_count = test_count + 1;
        
        test_negative_slope();
        test_count = test_count + 1;
        
        test_single_pixel();
        test_count = test_count + 1;
        
        test_single_pixel_no_read();
        test_count = test_count + 1;
        
        test_long_line();
        test_count = test_count + 1;
        
        test_long_line_no_read();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_RASTER_DONE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WAIT_STATE u_REQ_WAIT_STATE();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WAIT_STATE.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
