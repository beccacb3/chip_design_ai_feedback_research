`timescale 1ns/1ps

module tb_REQ_WAIT_STATE;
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
        if (busy_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state");
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state");
    endtask
    
    // Task to check line preparation after draw_line_i
    task check_line_prep(input logic [point_width-1:0] x0, y0, x1, y1);
        logic [point_width-1:0] xdiff, ydiff;
        logic [point_width-1:0] left_x, left_y, right_x, right_y;
        logic minor_slope_positive;
        
        // Calculate expected values
        xdiff = (x0 > x1) ? (x0 - x1) : (x1 - x0);
        ydiff = (y0 > y1) ? (y0 - y1) : (y1 - y0);
        
        // Reorder points based on spec: leftmost for x-major, bottommost for y-major
        // For horizontal lines (ydiff==0), use x-major
        // For vertical lines (xdiff==0), use y-major
        if (xdiff >= ydiff) begin
            // x-major: reorder by x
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
            minor_slope_positive = (right_y >= left_y) ? 1 : 0;
        end else begin
            // y-major: reorder by y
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
            minor_slope_positive = (right_x >= left_x) ? 1 : 0;
        end
        
        // Check busy_o
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i");
        
        // Check valid_o cleared
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 after draw_line_i");
        
        // Check x_major_o - use >= for horizontal/vertical edge cases
        if (x_major_o !== (xdiff >= ydiff))
            $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected %0d, got %0d", 
                   (xdiff >= ydiff), x_major_o);
        
        // Check state transition by observing outputs after one more clock
        @(posedge clk_i);
        #1;
        
        // Check that we're in line_prep_state (busy should still be high)
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] Should still be busy in line_prep_state");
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
        
        // Wait for line_prep_state to complete
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to line_state (busy still high)
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] Should be busy in line_state");
        
        // Wait for line_state to complete
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to raster_state (busy still high)
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] Should be busy in raster_state");
        
        // Wait a few more clocks to ensure stable operation
        repeat(3) @(posedge clk_i);
        #1;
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
        
        // Test 1: draw_started - basic line drawing initiation
        run_test(16'sd10, 16'sd10, 16'sd20, 16'sd20, "draw_started");
        
        // Test 2: x_reversed - x coordinates reversed
        run_test(16'sd20, 16'sd10, 16'sd10, 16'sd20, "x_reversed");
        
        // Test 3: x_normal - normal x direction
        run_test(16'sd10, 16'sd20, 16'sd20, 16'sd10, "x_normal");
        
        // Test 4: y_reversed - y coordinates reversed
        run_test(16'sd10, 16'sd20, 16'sd20, 16'sd10, "y_reversed");
        
        // Test 5: y_normal - normal y direction
        run_test(16'sd10, 16'sd10, 16'sd20, 16'sd20, "y_normal");
        
        // Test 6: horizontal_line - y coordinates equal
        run_test(16'sd5, 16'sd15, 16'sd25, 16'sd15, "horizontal_line");
        
        // Test 7: vertical_line - x coordinates equal
        run_test(16'sd15, 16'sd5, 16'sd15, 16'sd25, "vertical_line");
        
        // Test 8: single_point - both coordinates equal
        run_test(16'sd10, 16'sd10, 16'sd10, 16'sd10, "single_point");
        
        // All tests passed
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WAIT_STATE] Testbench timeout");
    end
    
endmodule
