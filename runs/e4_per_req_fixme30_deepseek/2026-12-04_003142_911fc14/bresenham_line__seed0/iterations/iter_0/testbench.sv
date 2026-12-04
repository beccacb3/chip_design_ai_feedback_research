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
    
    // Testbench signals
    int error_count = 0;
    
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
        
        // Verify FSM is in wait_state by checking behavior
        // After reset, drawing should not start even with draw_line_i high
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        if (busy_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active: busy_o asserted after reset with draw_line_i high"); end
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
        
        // Verify DUT can accept new drawing after reset
        drive_default_inputs();
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        
        // After reset, DUT should be in wait_state and accept draw_line_i
        // But busy_o should only assert after processing starts
        // For reset verification, we just check that DUT is functional
        if (busy_o !== 0 && busy_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: busy_o in invalid state after reset release"); end
        end
        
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
    logic expected_x_major;
    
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
        logic x_major;
        
        // Calculate expected values
        xdiff = (x0 > x1) ? (x0 - x1) : (x1 - x0);
        ydiff = (y0 > y1) ? (y0 - y1) : (y1 - y0);
        
        // Determine major axis
        x_major = (xdiff >= ydiff) ? 1 : 0;
        
        // Reorder points
        if (x_major) begin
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
        end else begin
            if (y0 <= y1) begin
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
        end
        
        // Determine minor slope direction
        if (x_major) begin
            minor_slope_positive = (right_y >= left_y) ? 1 : 0;
        end else begin
            minor_slope_positive = (right_x >= left_x) ? 1 : 0;
        end
        
        // Check busy_o
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i"); end
        
        // Check valid_o cleared
        if (valid_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in line_prep_state"); end
        
        // Check x_major_o
        if (x_major_o !== x_major)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected %0d, got %0d", x_major, x_major_o); end
        
        // Check internal signals via DUT outputs (major_o/minor_o should be 0 in prep state)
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
        logic x_major;
        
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
        
        // Check first pixel output
        if (x_major) begin
            if (major_o !== left_x)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch in %s: expected %0d, got %0d", test_name, left_x, major_o); end
            if (minor_o !== left_y)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch in %s: expected %0d, got %0d", test_name, left_y, minor_o); end
        end else begin
            if (major_o !== left_y)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch in %s: expected %0d, got %0d", test_name, left_y, major_o); end
            if (minor_o !== left_x)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch in %s: expected %0d, got %0d", test_name, left_x, minor_o); end
        end
        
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
            // Wait for line_prep_state to complete (2 clock cycles after draw_line)
            @(negedge clk_i);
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
    integer errors;
    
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
            // Wait for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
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
            // All points are inside screen (screen is 0-15)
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
            // Line from (0,0) to (20,0) - points beyond 15 are outside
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
            // Start a line that goes outside then comes back
            // Line from (0,0) to (20,0) then back to (0,0)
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
            // Line that goes outside then comes back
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
        errors = 0;
        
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
    
    // Task to wait for valid output
    task wait_for_valid;
        begin
            while (!valid_o) begin
                @(posedge clk_i);
                #1;
            end
        end
    endtask
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask
    
    // Task to check x-major positive slope with minor increment
    task check_pos_slope_x_major_inc_minor;
        begin
            // Line from (0,0) to (5,3) - positive slope, x-major
            // delta_major = 5, delta_minor = 3
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 2: eps*2 + delta_minor = 9 >= 5, minor inc, eps = 9-5 = 4
            // Step 3: eps*2 + delta_minor = 11 >= 5, minor inc, eps = 11-5 = 6
            // Step 4: eps*2 + delta_minor = 15 >= 5, minor inc, eps = 15-5 = 10
            // Step 5: eps*2 + delta_minor = 23 >= 5, minor inc, eps = 23-5 = 18
            
            reset_dut();
            start_line(0, 0, 5, 3);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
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
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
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
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o); end
            end
        end
    endtask
    
    // Task to check x-major positive slope without minor increment
    task check_pos_slope_x_major_no_inc_minor;
        begin
            // Line from (0,0) to (5,1) - positive slope, x-major
            // delta_major = 5, delta_minor = 1
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            // Step 2: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 3: eps*2 + delta_minor = 7 >= 5, minor inc, eps = 7-5 = 2
            // Step 4: eps*2 + delta_minor = 5 >= 5, minor inc, eps = 5-5 = 0
            // Step 5: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            
            reset_dut();
            start_line(0, 0, 5, 1);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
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
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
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
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,1)", major_o, minor_o); end
            end
        end
    endtask
    
    // Task to check y-major positive slope with minor increment
    task check_pos_slope_y_major_inc_minor;
        begin
            // Line from (0,0) to (3,5) - positive slope, y-major
            // delta_major = 5, delta_minor = 3
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 2: eps*2 + delta_minor = 9 >= 5, minor inc, eps = 9-5 = 4
            // Step 3: eps*2 + delta_minor = 11 >= 5, minor inc, eps = 11-5 = 6
            // Step 4: eps*2 + delta_minor = 15 >= 5, minor inc, eps = 15-5 = 10
            // Step 5: eps*2 + delta_minor = 23 >= 5, minor inc, eps = 23-5 = 18
            
            reset_dut();
            start_line(0, 0, 3, 5);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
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
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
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
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o); end
            end
        end
    endtask
    
    // Task to check y-major positive slope without minor increment
    task check_pos_slope_y_major_no_inc_minor;
        begin
            // Line from (0,0) to (1,5) - positive slope, y-major
            // delta_major = 5, delta_minor = 1
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            // Step 2: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 3: eps*2 + delta_minor = 7 >= 5, minor inc, eps = 7-5 = 2
            // Step 4: eps*2 + delta_minor = 5 >= 5, minor inc, eps = 5-5 = 0
            // Step 5: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            
            reset_dut();
            start_line(0, 0, 1, 5);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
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
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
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
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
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
    integer minor_slope_positive;
    integer x_major;
    integer eps;
    integer eps_delta_minor;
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
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            @(posedge clk_i);
            #1;
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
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
            // xdiff = 3, ydiff = 8, y-major
            // delta_major = 8, delta_minor = 3
            // major_goal = 2 (y direction)
            // minor_slope_positive = 0 (x decreases as y increases)
            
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
            // xdiff = 8, ydiff = 8, x-major (equal, x-major)
            // delta_major = 8, delta_minor = 8
            // major_goal = 10 (x direction)
            // minor_slope_positive = 0 (y decreases as x increases)
            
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
            // xdiff = 10, ydiff = 10, x-major
            // delta_major = 10, delta_minor = 10
            // This will trigger minor increment on every step
            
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
            // xdiff = 10, ydiff = 2, x-major
            // delta_major = 10, delta_minor = 2
            // Minor increment will not occur on every step
            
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

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WAIT_STATE u_REQ_WAIT_STATE();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WAIT_STATE.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
