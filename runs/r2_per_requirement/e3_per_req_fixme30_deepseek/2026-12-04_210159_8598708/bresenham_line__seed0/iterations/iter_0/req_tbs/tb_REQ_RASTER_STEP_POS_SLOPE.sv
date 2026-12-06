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
    
    // Task to read next pixel
    task read_next_pixel();
        @(posedge clk_i);
        #1;
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    endtask
    
    // Task to wait for busy to go high
    task wait_busy_high();
        wait(busy_o == 1);
        #1;
    endtask
    
    // Task to wait for valid pixel
    task wait_valid_pixel();
        wait(valid_o == 1);
        #1;
    endtask
    
    // Test 1: pos_slope_x_major - positive slope, x-major, increment minor
    task test_pos_slope_x_major_inc();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] major_goal;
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
        #1;
        
        // Check initial point
        if (x_major_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 1 for x-major line");
        end
        
        // Expected values for line (0,0) to (10,5)
        // delta_major = 10, delta_minor = 5
        // eps starts at 0
        // First pixel: (0,0)
        expected_major = 0;
        expected_minor = 0;
        
        if (major_o !== expected_major || minor_o !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                   expected_major, expected_minor, major_o, minor_o);
        end
        
        // Read next pixels and verify Bresenham algorithm
        // For line (0,0) to (10,5):
        // eps starts at 0
        // eps_delta_minor = 2*eps + delta_minor
        // If eps_delta_minor >= delta_major, increment minor and eps -= delta_major
        // Always increment major and eps += delta_minor
        
        delta_major = 10;
        delta_minor = 5;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        major_goal = 10;
        
        // Expected sequence: (0,0), (1,0), (2,1), (3,1), (4,2), (5,2), (6,3), (7,3), (8,4), (9,4), (10,5)
        // Check first few steps
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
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
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o);
            end
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_x_major_inc");
    endtask
    
    // Test 2: pos_slope_y_major - positive slope, y-major
    task test_pos_slope_y_major();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] major_goal;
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
        #1;
        
        // Check x_major_o should be 0 for y-major line
        if (x_major_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 0 for y-major line");
        end
        
        // For y-major, major is y, minor is x
        // delta_major = 10, delta_minor = 5
        // First pixel: (0,0) - major=0, minor=0
        expected_major = 0;
        expected_minor = 0;
        
        if (major_o !== expected_major || minor_o !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch for y-major. Expected (%0d,%0d), got (%0d,%0d)", 
                   expected_major, expected_minor, major_o, minor_o);
        end
        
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
            #1;
            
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
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Y-major step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o);
            end
            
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
        #1;
        
        // Check initial point
        if (major_o !== 0 || minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch. Expected (0,0), got (%0d,%0d)", 
                   major_o, minor_o);
        end
        
        // For line (0,0) to (4,3):
        // delta_major = 4, delta_minor = 3
        // eps starts at 0
        // Step 1: eps_delta_minor = 3 < 4, so no minor inc, eps = 3
        // Step 2: eps_delta_minor = 6+3 = 9 >= 4, minor inc, eps = 3+3-4 = 2
        // Step 3: eps_delta_minor = 4+3 = 7 >= 4, minor inc, eps = 2+3-4 = 1
        // Step 4: eps_delta_minor = 2+3 = 5 >= 4, minor inc, eps = 1+3-4 = 0
        
        delta_major = 4;
        delta_minor = 3;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Check first 3 steps
        for (steps = 0; steps < 3; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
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
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Inc-minor step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o);
            end
            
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
        #1;
        
        // Check initial point
        if (major_o !== 0 || minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch. Expected (0,0), got (%0d,%0d)", 
                   major_o, minor_o);
        end
        
        // For line (0,0) to (10,2):
        // delta_major = 10, delta_minor = 2
        // eps starts at 0
        // Step 1: eps_delta_minor = 2 < 10, no minor inc, eps = 2
        // Step 2: eps_delta_minor = 4+2 = 6 < 10, no minor inc, eps = 4
        // Step 3: eps_delta_minor = 8+2 = 10 >= 10, minor inc, eps = 4+2-10 = -4
        // Step 4: eps_delta_minor = -8+2 = -6 < 10, no minor inc, eps = -2
        // Step 5: eps_delta_minor = -4+2 = -2 < 10, no minor inc, eps = 0
        
        delta_major = 10;
        delta_minor = 2;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Check first 5 steps
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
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
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No-inc-minor step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o);
            end
            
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
