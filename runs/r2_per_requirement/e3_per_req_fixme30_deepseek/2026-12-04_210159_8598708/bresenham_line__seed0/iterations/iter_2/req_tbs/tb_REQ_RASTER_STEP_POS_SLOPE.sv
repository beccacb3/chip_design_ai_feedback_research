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
    
    // Test control
    int test_num;
    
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
    task start_line(input signed [point_width-1:-subpixel_width] x0,
                    input signed [point_width-1:-subpixel_width] y0,
                    input signed [point_width-1:-subpixel_width] x1,
                    input signed [point_width-1:-subpixel_width] y1);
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
    
    // Task to wait for busy to go high
    task wait_busy_high();
        while (busy_o !== 1) begin
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to wait for valid pixel with clock synchronization
    task wait_valid_pixel();
        logic found;
        found = 0;
        while (!found) begin
            @(posedge clk_i);
            #1;
            if (valid_o) found = 1;
        end
    endtask
    
    // Task to read next pixel with proper synchronization
    task read_next_pixel();
        // Assert read_pixel_i for one clock cycle
        @(posedge clk_i);
        #1;
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    endtask
    
    // Task to verify a pixel output
    task check_pixel(input int step_num, 
                     input logic signed [point_width-1:0] exp_major,
                     input logic signed [point_width-1:0] exp_minor,
                     input string test_name);
        if (major_o !== exp_major || minor_o !== exp_minor) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                   test_name, step_num, exp_major, exp_minor, major_o, minor_o);
        end
    endtask
    
    // Test 1: pos_slope_x_major - positive slope, x-major, increment minor
    task test_pos_slope_x_major_inc();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_x_major_inc");
        
        reset_dut();
        
        // Line from (0,0) to (10,5) - x-major, positive slope
        start_line(0, 0, 10, 5);
        wait_busy_high();
        
        // Wait for first valid pixel (initial point)
        wait_valid_pixel();
        
        // Check initial point
        if (x_major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 1 for x-major line");
        end
        
        // Expected values for line (0,0) to (10,5)
        expected_major = 0;
        expected_minor = 0;
        check_pixel(0, expected_major, expected_minor, "pos_slope_x_major_inc");
        
        // Read next pixels and verify Bresenham algorithm
        delta_major = 10;
        delta_minor = 5;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Expected sequence: (0,0), (1,0), (2,1), (3,1), (4,2), (5,2), (6,3), (7,3), (8,4), (9,4), (10,5)
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            
            // Calculate expected next point
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            check_pixel(steps+1, expected_major, expected_minor, "pos_slope_x_major_inc");
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_x_major_inc");
    endtask
    
    // Test 2: pos_slope_y_major - positive slope, y-major
    task test_pos_slope_y_major();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_y_major");
        
        reset_dut();
        
        // Line from (0,0) to (5,10) - y-major, positive slope
        start_line(0, 0, 5, 10);
        wait_busy_high();
        
        // Wait for first valid pixel
        wait_valid_pixel();
        
        // Check x_major_o should be 0 for y-major line
        if (x_major_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 0 for y-major line");
        end
        
        // For y-major, major is y, minor is x
        expected_major = 0;
        expected_minor = 0;
        check_pixel(0, expected_major, expected_minor, "pos_slope_y_major");
        
        // Read next pixels and verify
        delta_major = 10;
        delta_minor = 5;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Expected sequence: (0,0), (0,1), (1,2), (1,3), (2,4), (2,5), (3,6), (3,7), (4,8), (4,9), (5,10)
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            
            // Calculate expected next point
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            check_pixel(steps+1, expected_major, expected_minor, "pos_slope_y_major");
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_y_major");
    endtask
    
    // Test 3: pos_slope_inc_minor - positive slope, minor increment occurs
    task test_pos_slope_inc_minor();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_inc_minor");
        
        reset_dut();
        
        // Line from (0,0) to (4,3) - x-major, positive slope, minor increments
        start_line(0, 0, 4, 3);
        wait_busy_high();
        
        // Wait for first valid pixel
        wait_valid_pixel();
        
        // Check initial point
        check_pixel(0, 0, 0, "pos_slope_inc_minor");
        
        // For line (0,0) to (4,3):
        delta_major = 4;
        delta_minor = 3;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Check first 3 steps
        for (steps = 0; steps < 3; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            
            // Calculate expected
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            check_pixel(steps+1, expected_major, expected_minor, "pos_slope_inc_minor");
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_inc_minor");
    endtask
    
    // Test 4: pos_slope_no_inc_minor - positive slope, no minor increment
    task test_pos_slope_no_inc_minor();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_no_inc_minor");
        
        reset_dut();
        
        // Line from (0,0) to (10,2) - x-major, positive slope, minor rarely increments
        start_line(0, 0, 10, 2);
        wait_busy_high();
        
        // Wait for first valid pixel
        wait_valid_pixel();
        
        // Check initial point
        check_pixel(0, 0, 0, "pos_slope_no_inc_minor");
        
        // For line (0,0) to (10,2):
        delta_major = 10;
        delta_minor = 2;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Check first 5 steps
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            
            // Calculate expected
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            check_pixel(steps+1, expected_major, expected_minor, "pos_slope_no_inc_minor");
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_no_inc_minor");
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_pos_slope_x_major_inc();
        test_pos_slope_y_major();
        test_pos_slope_inc_minor();
        test_pos_slope_no_inc_minor();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Testbench timeout");
    end

endmodule
