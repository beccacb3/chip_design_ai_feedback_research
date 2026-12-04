`timescale 1ns/1ps

module tb_REQ_RASTER_STEP_NEG_SLOPE;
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
    integer expected_major;
    integer expected_minor;
    integer expected_eps;
    integer delta_major;
    integer delta_minor;
    integer major_goal;
    integer major_dir;
    integer minor_dir;
    integer pixel_count;
    integer max_pixels;
    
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
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: valid_o mismatch. Expected %0d, got %0d", scenario, exp_valid, valid_o);
            end
            if (exp_valid) begin
                if (major_o !== exp_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: major_o mismatch. Expected %0d, got %0d", scenario, exp_major, major_o);
                end
                if (minor_o !== exp_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: minor_o mismatch. Expected %0d, got %0d", scenario, exp_minor, minor_o);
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
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: x_major_o should be 0 for y-major line");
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
            max_pixels = 20;
            pixel_count = 0;
            
            // Read pixels until line complete or max pixels reached
            while (busy_o && pixel_count < max_pixels) begin
                read_next_pixel();
                pixel_count++;
                
                // Check if valid pixel is output
                if (valid_o) begin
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
            end
            
            // Check that we reached the goal
            if (expected_major != major_goal) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Line not complete. Expected major %0d, got %0d", major_goal, expected_major);
            end
            
            // Check busy_o is deasserted
            if (busy_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: busy_o should be 0 after line complete");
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
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: x_major_o should be 1 for x-major line");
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
            max_pixels = 20;
            pixel_count = 0;
            
            // Read pixels until line complete or max pixels reached
            while (busy_o && pixel_count < max_pixels) begin
                read_next_pixel();
                pixel_count++;
                
                // Check if valid pixel is output
                if (valid_o) begin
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
            end
            
            // Check that we reached the goal
            if (expected_major != major_goal) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: Line not complete. Expected major %0d, got %0d", major_goal, expected_major);
            end
            
            // Check busy_o is deasserted
            if (busy_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: busy_o should be 0 after line complete");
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
            max_pixels = 20;
            pixel_count = 0;
            
            // Read pixels until line complete or max pixels reached
            while (busy_o && pixel_count < max_pixels) begin
                read_next_pixel();
                pixel_count++;
                
                // Check if valid pixel is output
                if (valid_o) begin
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
            end
            
            // Check that we reached the goal
            if (expected_major != major_goal) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: Line not complete. Expected major %0d, got %0d", major_goal, expected_major);
            end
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
            max_pixels = 20;
            pixel_count = 0;
            
            // Read pixels until line complete or max pixels reached
            while (busy_o && pixel_count < max_pixels) begin
                read_next_pixel();
                pixel_count++;
                
                // Check if valid pixel is output
                if (valid_o) begin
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
            end
            
            // Check that we reached the goal
            if (expected_major != major_goal) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: Line not complete. Expected major %0d, got %0d", major_goal, expected_major);
            end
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Simulation timeout");
    end

endmodule
