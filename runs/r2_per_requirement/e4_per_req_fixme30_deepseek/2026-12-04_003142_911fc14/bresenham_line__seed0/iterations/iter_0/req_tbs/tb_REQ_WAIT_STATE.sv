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
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state");
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state");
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
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i");
        
        // Check valid_o cleared
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in line_prep_state");
        
        // Check x_major_o
        if (x_major_o !== x_major)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected %0d, got %0d", x_major, x_major_o);
        
        // Check internal signals via DUT outputs (major_o/minor_o should be 0 in prep state)
        if (major_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o should be 0 in line_prep_state");
        if (minor_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o should be 0 in line_prep_state");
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
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should remain 1");
        
        // Wait for line_state
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to line_state (busy should still be 1)
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 in line_state");
        
        // Wait for raster_state
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to raster_state
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 in raster_state");
        
        // Check that valid_o is set in raster_state
        if (valid_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 1 in raster_state");
        
        // Check first pixel output
        if (x_major) begin
            if (major_o !== left_x)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch in %s: expected %0d, got %0d", test_name, left_x, major_o);
            if (minor_o !== left_y)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch in %s: expected %0d, got %0d", test_name, left_y, minor_o);
        end else begin
            if (major_o !== left_y)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch in %s: expected %0d, got %0d", test_name, left_y, major_o);
            if (minor_o !== left_x)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch in %s: expected %0d, got %0d", test_name, left_x, minor_o);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WAIT_STATE] Testbench timeout");
    end

endmodule
