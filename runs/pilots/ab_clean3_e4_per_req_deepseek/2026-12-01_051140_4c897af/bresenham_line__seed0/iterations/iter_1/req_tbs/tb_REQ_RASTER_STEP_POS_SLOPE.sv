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
    
    // Task to read next pixel with proper handshaking
    task read_next_pixel();
        // Wait for valid output
        wait(valid_o == 1);
        #1;
        // Assert read_pixel_i
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        // Wait for valid to deassert (pixel consumed)
        @(posedge clk_i);
        #1;
    endtask
    
    // Task to verify a raster step
    task check_raster_step(input logic x_major,
                          input logic [point_width-1:0] expected_major_val,
                          input logic [point_width-1:0] expected_minor_val,
                          input string scenario_name);
        // Wait for valid output
        wait(valid_o == 1);
        #1;
        
        // Check major
        if (major_o !== expected_major_val) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: major_o = %0d, expected %0d", 
                   scenario_name, major_o, expected_major_val);
        end
        
        // Check minor
        if (minor_o !== expected_minor_val) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: minor_o = %0d, expected %0d", 
                   scenario_name, minor_o, expected_minor_val);
        end
        
        // Check x_major_o
        if (x_major_o !== x_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: x_major_o = %0d, expected %0d", 
                   scenario_name, x_major_o, x_major);
        end
    endtask
    
    // Test 1: pos_slope_x_major - x-major line with positive slope
    task test_pos_slope_x_major();
        logic [point_width-1:0] major_val, minor_val;
        
        // Line from (0,0) to (5,3) - x-major, positive slope
        start_line(0, 0, 5, 3);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check x_major_o
        if (x_major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: x_major_o = %0d, expected 1", x_major_o);
        end
        
        // Check first pixel (0,0)
        check_raster_step(1, 0, 0, "pos_slope_x_major");
        
        // Read and check each pixel
        major_val = 0;
        minor_val = 0;
        
        // Pixel 1: (1,0)
        read_next_pixel();
        major_val = 1;
        check_raster_step(1, major_val, minor_val, "pos_slope_x_major");
        
        // Pixel 2: (2,1) - minor increments
        read_next_pixel();
        major_val = 2;
        minor_val = 1;
        check_raster_step(1, major_val, minor_val, "pos_slope_x_major");
        
        // Pixel 3: (3,1)
        read_next_pixel();
        major_val = 3;
        check_raster_step(1, major_val, minor_val, "pos_slope_x_major");
        
        // Pixel 4: (4,2) - minor increments
        read_next_pixel();
        major_val = 4;
        minor_val = 2;
        check_raster_step(1, major_val, minor_val, "pos_slope_x_major");
        
        // Pixel 5: (5,3) - final pixel
        read_next_pixel();
        major_val = 5;
        minor_val = 3;
        check_raster_step(1, major_val, minor_val, "pos_slope_x_major");
        
        // Verify line complete
        #10;
        if (busy_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: Line not complete, busy_o = %0d", busy_o);
        end
    endtask
    
    // Test 2: pos_slope_y_major - y-major line with positive slope
    task test_pos_slope_y_major();
        logic [point_width-1:0] major_val, minor_val;
        
        // Line from (0,0) to (3,5) - y-major, positive slope
        start_line(0, 0, 3, 5);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check x_major_o
        if (x_major_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: x_major_o = %0d, expected 0", x_major_o);
        end
        
        // Check first pixel (0,0)
        check_raster_step(0, 0, 0, "pos_slope_y_major");
        
        // Read and check each pixel
        major_val = 0;
        minor_val = 0;
        
        // Pixel 1: (1,0)
        read_next_pixel();
        major_val = 1;
        check_raster_step(0, major_val, minor_val, "pos_slope_y_major");
        
        // Pixel 2: (2,1) - minor increments
        read_next_pixel();
        major_val = 2;
        minor_val = 1;
        check_raster_step(0, major_val, minor_val, "pos_slope_y_major");
        
        // Pixel 3: (3,1)
        read_next_pixel();
        major_val = 3;
        check_raster_step(0, major_val, minor_val, "pos_slope_y_major");
        
        // Pixel 4: (4,2) - minor increments
        read_next_pixel();
        major_val = 4;
        minor_val = 2;
        check_raster_step(0, major_val, minor_val, "pos_slope_y_major");
        
        // Pixel 5: (5,3) - final pixel
        read_next_pixel();
        major_val = 5;
        minor_val = 3;
        check_raster_step(0, major_val, minor_val, "pos_slope_y_major");
        
        // Verify line complete
        #10;
        if (busy_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: Line not complete, busy_o = %0d", busy_o);
        end
    endtask
    
    // Test 3: pos_slope_inc_minor - positive slope with minor increment
    task test_pos_slope_inc_minor();
        logic [point_width-1:0] major_val, minor_val;
        
        // Line from (0,0) to (4,3) - x-major, positive slope
        start_line(0, 0, 4, 3);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check first pixel (0,0)
        check_raster_step(1, 0, 0, "pos_slope_inc_minor");
        
        // Read and check each pixel
        major_val = 0;
        minor_val = 0;
        
        // Pixel 1: (1,0)
        read_next_pixel();
        major_val = 1;
        check_raster_step(1, major_val, minor_val, "pos_slope_inc_minor");
        
        // Pixel 2: (2,1) - minor increments
        read_next_pixel();
        major_val = 2;
        minor_val = 1;
        check_raster_step(1, major_val, minor_val, "pos_slope_inc_minor");
        
        // Pixel 3: (3,2) - minor increments
        read_next_pixel();
        major_val = 3;
        minor_val = 2;
        check_raster_step(1, major_val, minor_val, "pos_slope_inc_minor");
        
        // Pixel 4: (4,3) - final pixel
        read_next_pixel();
        major_val = 4;
        minor_val = 3;
        check_raster_step(1, major_val, minor_val, "pos_slope_inc_minor");
        
        // Verify line complete
        #10;
        if (busy_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: Line not complete, busy_o = %0d", busy_o);
        end
    endtask
    
    // Test 4: pos_slope_no_inc_minor - positive slope without minor increment
    task test_pos_slope_no_inc_minor();
        logic [point_width-1:0] major_val, minor_val;
        
        // Line from (0,0) to (5,1) - x-major, positive slope
        start_line(0, 0, 5, 1);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check first pixel (0,0)
        check_raster_step(1, 0, 0, "pos_slope_no_inc_minor");
        
        // Read and check each pixel
        major_val = 0;
        minor_val = 0;
        
        // Pixel 1: (1,0)
        read_next_pixel();
        major_val = 1;
        check_raster_step(1, major_val, minor_val, "pos_slope_no_inc_minor");
        
        // Pixel 2: (2,0)
        read_next_pixel();
        major_val = 2;
        check_raster_step(1, major_val, minor_val, "pos_slope_no_inc_minor");
        
        // Pixel 3: (3,0)
        read_next_pixel();
        major_val = 3;
        check_raster_step(1, major_val, minor_val, "pos_slope_no_inc_minor");
        
        // Pixel 4: (4,1) - minor increments
        read_next_pixel();
        major_val = 4;
        minor_val = 1;
        check_raster_step(1, major_val, minor_val, "pos_slope_no_inc_minor");
        
        // Pixel 5: (5,1) - final pixel
        read_next_pixel();
        major_val = 5;
        check_raster_step(1, major_val, minor_val, "pos_slope_no_inc_minor");
        
        // Verify line complete
        #10;
        if (busy_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: Line not complete, busy_o = %0d", busy_o);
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
