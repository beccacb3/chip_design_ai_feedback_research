`timescale 1ns/1ps

module tb_REQ_RASTER_STEP_POS_SLOPE;
    // DUT interface
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test variables
    int test_num;
    logic signed [point_width-1:0] expected_major, expected_minor;
    logic [point_width-1:0] xdiff, ydiff;
    logic [point_width-1:0] delta_major, delta_minor;
    logic minor_slope_positive;
    logic [point_width-1:0] eps;
    logic [point_width-1:0] eps_delta_minor;
    logic [point_width-1:0] major_goal;
    logic [point_width-1:0] major_start, minor_start;
    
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
    
    // Task to start line drawing
    task start_line(input logic signed [point_width-1:-subpixel_width] x0,
                    input logic signed [point_width-1:-subpixel_width] y0,
                    input logic signed [point_width-1:-subpixel_width] x1,
                    input logic signed [point_width-1:-subpixel_width] y1);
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
    endtask
    
    // Task to read next pixel
    task read_next_pixel();
        @(posedge clk_i);
        #1;
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    endtask
    
    // Task to check raster step for positive slope
    task check_pos_slope_step(input logic x_major,
                              input logic [point_width-1:0] major_start_val,
                              input logic [point_width-1:0] minor_start_val,
                              input logic [point_width-1:0] major_goal_val,
                              input logic [point_width-1:0] delta_major_val,
                              input logic [point_width-1:0] delta_minor_val,
                              input logic [point_width-1:0] eps_val,
                              input logic expect_inc_minor,
                              input string scenario_name);
        logic [point_width-1:0] expected_eps;
        logic [point_width-1:0] expected_major_next;
        logic [point_width-1:0] expected_minor_next;
        
        // Calculate expected values
        expected_major_next = major_start_val + 1;
        expected_eps = eps_val + delta_minor_val;
        
        if (expect_inc_minor) begin
            expected_minor_next = minor_start_val + 1;
            expected_eps = expected_eps - delta_major_val;
        end else begin
            expected_minor_next = minor_start_val;
        end
        
        // Wait for raster state and check
        wait(busy_o == 1);
        wait(valid_o == 1);
        #1;
        
        // Check major increment
        if (major_o !== expected_major_next) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: major_o = %0d, expected %0d", 
                   scenario_name, major_o, expected_major_next);
        end
        
        // Check minor
        if (minor_o !== expected_minor_next) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: minor_o = %0d, expected %0d", 
                   scenario_name, minor_o, expected_minor_next);
        end
        
        // Check x_major_o
        if (x_major_o !== x_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: x_major_o = %0d, expected %0d", 
                   scenario_name, x_major_o, x_major);
        end
        
        // Read next pixel to advance
        read_next_pixel();
        
        // Check error term indirectly through next step behavior
        // Read one more pixel to verify error term adjustment
        if (major_o < major_goal_val) begin
            logic [point_width-1:0] next_eps;
            logic [point_width-1:0] next_major, next_minor;
            
            next_major = major_o;
            next_minor = minor_o;
            next_eps = expected_eps;
            
            // Wait for next valid output
            wait(valid_o == 1);
            #1;
            
            // Check next step
            if (major_o !== next_major + 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Error term not adjusted correctly", scenario_name);
            end
            
            // Check if minor should increment based on error
            if ((next_eps + delta_minor_val) >= delta_major_val) begin
                if (minor_o !== next_minor + 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Minor should have incremented", scenario_name);
                end
            end else begin
                if (minor_o !== next_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Minor should not have incremented", scenario_name);
                end
            end
        end
        
    endtask
    
    // Test 1: pos_slope_x_major - x-major line with positive slope
    task test_pos_slope_x_major();
        // Line from (0,0) to (5,3) - x-major, positive slope
        start_line(0, 0, 5, 3);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check x_major_o
        if (x_major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: x_major_o = %0d, expected 1", x_major_o);
        end
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o);
        end
        
        // Read through line and verify steps
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: major_o = %0d, expected 1", major_o);
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: major_o = %0d, expected 2", major_o);
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 5 || minor_o !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: Final pixel = (%0d,%0d), expected (5,3)", major_o, minor_o);
        end
    endtask
    
    // Test 2: pos_slope_y_major - y-major line with positive slope
    task test_pos_slope_y_major();
        // Line from (0,0) to (3,5) - y-major, positive slope
        start_line(0, 0, 3, 5);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check x_major_o
        if (x_major_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: x_major_o = %0d, expected 0", x_major_o);
        end
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o);
        end
        
        // Read through line and verify steps
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: major_o = %0d, expected 1", major_o);
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: major_o = %0d, expected 2", major_o);
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 5 || minor_o !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: Final pixel = (%0d,%0d), expected (5,3)", major_o, minor_o);
        end
    endtask
    
    // Test 3: pos_slope_inc_minor - positive slope with minor increment
    task test_pos_slope_inc_minor();
        // Line from (0,0) to (4,3) - x-major, positive slope, will increment minor
        start_line(0, 0, 4, 3);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o);
        end
        
        // Read through line and verify minor increments occur
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: major_o = %0d, expected 1", major_o);
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: major_o = %0d, expected 2", major_o);
        end
        
        // Check that minor has incremented at some point
        if (minor_o === 0) begin
            // Read more pixels
            read_next_pixel();
            wait(valid_o == 1);
            #1;
            if (minor_o === 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: Minor never incremented");
            end
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 4 || minor_o !== 3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: Final pixel = (%0d,%0d), expected (4,3)", major_o, minor_o);
        end
    endtask
    
    // Test 4: pos_slope_no_inc_minor - positive slope without minor increment
    task test_pos_slope_no_inc_minor();
        // Line from (0,0) to (5,1) - x-major, positive slope, minor rarely increments
        start_line(0, 0, 5, 1);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o);
        end
        
        // Read through line and verify steps
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: major_o = %0d, expected 1", major_o);
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: major_o = %0d, expected 2", major_o);
        end
        
        // Check that minor stays 0 for first few pixels
        if (minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: minor_o = %0d, expected 0", minor_o);
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 5 || minor_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: Final pixel = (%0d,%0d), expected (5,1)", major_o, minor_o);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: pos_slope_x_major
        test_num++;
        $display("Running test %0d: pos_slope_x_major", test_num);
        test_pos_slope_x_major();
        reset_dut();
        
        // Test 2: pos_slope_y_major
        test_num++;
        $display("Running test %0d: pos_slope_y_major", test_num);
        test_pos_slope_y_major();
        reset_dut();
        
        // Test 3: pos_slope_inc_minor
        test_num++;
        $display("Running test %0d: pos_slope_inc_minor", test_num);
        test_pos_slope_inc_minor();
        reset_dut();
        
        // Test 4: pos_slope_no_inc_minor
        test_num++;
        $display("Running test %0d: pos_slope_no_inc_minor", test_num);
        test_pos_slope_no_inc_minor();
        reset_dut();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Simulation timeout");
    end

endmodule
