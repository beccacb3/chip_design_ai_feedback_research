`timescale 1ns/1ps

module tb_REQ_RASTER_STEP_POS_SLOPE;
    // DUT interface parameters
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
    
    // Testbench control
    integer test_num = 0;
    
    // DUT instantiation
    bresenham_line dut(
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
            @(posedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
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
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            // Wait for busy to go high
            @(posedge clk_i);
            #1;
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] busy_o not set after draw_line_i");
            end
        end
    endtask
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            @(negedge clk_i);
            read_pixel_i = 1;
            @(negedge clk_i);
            read_pixel_i = 0;
            // Wait for valid_o
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] valid_o not set after read_pixel_i");
            end
        end
    endtask
    
    // Task to verify a line with positive slope
    task check_pos_slope_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        input integer expected_x_major;
        input integer expected_delta_major;
        input integer expected_delta_minor;
        input integer expected_major_goal;
        input integer expected_minor_goal;
        integer i;
        integer expected_major, expected_minor;
        integer eps;
        integer delta_major, delta_minor;
        integer major_goal, minor_goal;
        integer num_steps;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Line (%0d,%0d) to (%0d,%0d)", test_num, x0, y0, x1, y1);
            
            reset_dut();
            start_line(x0, y0, x1, y1);
            
            // Wait for first valid pixel (line_state)
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No initial valid pixel");
            end
            
            // Check x_major_o
            if (x_major_o !== expected_x_major) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o mismatch: got %0d, expected %0d", x_major_o, expected_x_major);
            end
            
            // Check first pixel
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Initialize expected values
            delta_major = expected_delta_major;
            delta_minor = expected_delta_minor;
            major_goal = expected_major_goal;
            minor_goal = expected_minor_goal;
            eps = 2 * delta_minor - delta_major;
            expected_major = 0;
            expected_minor = 0;
            num_steps = delta_major;
            
            // Read pixels until major reaches goal
            for (i = 0; i < num_steps; i++) begin
                read_next_pixel();
                
                // Check major increment
                expected_major = expected_major + 1;
                if (major_o !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major_o mismatch at step %0d: got %0d, expected %0d", i+1, major_o, expected_major);
                end
                
                // Check minor based on eps
                if (eps >= delta_major) begin
                    expected_minor = expected_minor + 1;
                    eps = eps + 2 * delta_minor - 2 * delta_major;
                end else begin
                    eps = eps + 2 * delta_minor;
                end
                
                if (minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor_o mismatch at step %0d: got %0d, expected %0d", i+1, minor_o, expected_minor);
                end
            end
            
            // Check final pixel
            if (major_o !== major_goal || minor_o !== minor_goal) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (%0d,%0d)", major_o, minor_o, major_goal, minor_goal);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RASTER_STEP_POS_SLOPE tests");
        
        // Test 1: pos_slope_x_major - positive slope, x-major, with minor increments
        // Line from (0,0) to (5,3) - slope 0.6, x-major
        check_pos_slope_line(0, 0, 5, 3, 1, 5, 3, 5, 3);
        
        // Test 2: pos_slope_y_major - positive slope, y-major
        // Line from (0,0) to (3,5) - slope 1.67, y-major
        check_pos_slope_line(0, 0, 3, 5, 0, 5, 3, 5, 3);
        
        // Test 3: pos_slope_inc_minor - specifically test minor increment
        // Line from (0,0) to (4,3) - slope 0.75, x-major, multiple minor increments
        check_pos_slope_line(0, 0, 4, 3, 1, 4, 3, 4, 3);
        
        // Test 4: pos_slope_no_inc_minor - test when minor doesn't increment
        // Line from (0,0) to (4,1) - slope 0.25, x-major, only one minor increment
        check_pos_slope_line(0, 0, 4, 1, 1, 4, 1, 4, 1);
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Global timeout");
    end

endmodule
