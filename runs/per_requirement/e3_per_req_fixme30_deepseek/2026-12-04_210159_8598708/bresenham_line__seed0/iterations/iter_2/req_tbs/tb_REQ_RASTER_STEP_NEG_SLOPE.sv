`timescale 1ns/1ps

module tb_REQ_RASTER_STEP_NEG_SLOPE;
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT interface signals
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
    
    // Testbench local variables
    integer test_num;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg expected_x_major;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to apply reset
    task apply_reset;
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
            #1;
            rst_i = 0;
            @(negedge clk_i);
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
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            // Wait for line_prep and line_state transitions
            // Need to wait until busy_o is asserted and then wait for raster_state
            wait(busy_o === 1);
            // Wait for line_state to complete and enter raster_state
            repeat(3) @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to read next pixel - fixed timing
    task read_next_pixel;
        begin
            @(negedge clk_i);
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Wait for DUT to process and update outputs
            @(negedge clk_i);
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check output
    task check_output;
        input [point_width-1:0] exp_major;
        input [point_width-1:0] exp_minor;
        input exp_x_major;
        input exp_valid;
        begin
            if (valid_o !== exp_valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] valid_o mismatch: expected %0d, got %0d", exp_valid, valid_o);
            end
            if (exp_valid) begin
                if (major_o !== exp_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] major_o mismatch: expected %0d, got %0d", exp_major, major_o);
                end
                if (minor_o !== exp_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor_o mismatch: expected %0d, got %0d", exp_minor, minor_o);
                end
                if (x_major_o !== exp_x_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o mismatch: expected %0d, got %0d", exp_x_major, x_major_o);
                end
            end
        end
    endtask
    
    // Test 1: neg_slope_y_major - y-major line with negative slope
    task test_neg_slope_y_major;
        begin
            test_num = 1;
            $display("Starting test %0d: neg_slope_y_major", test_num);
            apply_reset;
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            start_line(0, 10, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line");
            if (x_major_o !== 0) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 0 for y-major line");
            
            // Expected initial point: major=10, minor=0 (y-major, starting from y=10)
            expected_major = 10;
            expected_minor = 0;
            expected_x_major = 0;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // For y-major negative slope: major decrements, minor increments when error condition met
            // delta_major = 10, delta_minor = 5, eps starts at 0
            // eps_delta_minor = 2*eps - delta_minor
            // First step: eps=0, eps_delta_minor=-5 < 0, so no minor increment
            expected_major = 9;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Second step: eps=10, eps_delta_minor=20-5=15 >= 0, minor increments
            expected_major = 8;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Third step: eps=15, eps_delta_minor=30-5=25 >= 0, minor increments
            expected_major = 7;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fourth step: eps=20, eps_delta_minor=40-5=35 >= 0, minor increments
            expected_major = 6;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fifth step: eps=25, eps_delta_minor=50-5=45 >= 0, minor increments
            expected_major = 5;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Sixth step: eps=30, eps_delta_minor=60-5=55 >= 0, minor increments
            expected_major = 4;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Seventh step: eps=35, eps_delta_minor=70-5=65 >= 0, minor increments
            expected_major = 3;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Eighth step: eps=40, eps_delta_minor=80-5=75 >= 0, minor increments
            expected_major = 2;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Ninth step: eps=45, eps_delta_minor=90-5=85 >= 0, minor increments
            expected_major = 1;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Tenth step: eps=50, eps_delta_minor=100-5=95 >= 0, minor increments
            expected_major = 0;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete");
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Test 2: neg_slope_x_major - x-major line with negative slope
    task test_neg_slope_x_major;
        begin
            test_num = 2;
            $display("Starting test %0d: neg_slope_x_major", test_num);
            apply_reset;
            
            // Line from (0, 10) to (10, 0) - x-major, negative slope
            start_line(0, 10, 10, 0);
            
            // Check busy and x_major
            if (!busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line");
            if (x_major_o !== 1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 1 for x-major line");
            
            // Expected initial point: major=0, minor=10 (x-major, starting from x=0)
            expected_major = 0;
            expected_minor = 10;
            expected_x_major = 1;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // For x-major negative slope: major increments, minor decrements when error condition met
            // delta_major = 10, delta_minor = 10, eps starts at 0
            // eps_delta_minor = 2*eps - delta_minor
            // First step: eps=0, eps_delta_minor=-10 < 0, so no minor decrement
            expected_major = 1;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Second step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 2;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Third step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 3;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fourth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 4;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fifth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 5;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Sixth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 6;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Seventh step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 7;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Eighth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 8;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Ninth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 9;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Tenth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 10;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete");
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Test 3: neg_slope_inc_minor - negative slope with minor increment
    task test_neg_slope_inc_minor;
        begin
            test_num = 3;
            $display("Starting test %0d: neg_slope_inc_minor", test_num);
            apply_reset;
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            // delta_major = 10, delta_minor = 5
            // eps starts at 0, eps_delta_minor = 2*eps - delta_minor
            // When eps_delta_minor >= 0, minor increments
            start_line(0, 10, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line");
            if (x_major_o !== 0) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 0 for y-major line");
            
            // Expected initial point: major=10, minor=0
            expected_major = 10;
            expected_minor = 0;
            expected_x_major = 0;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 1: eps=0, eps_delta_minor=-5 < 0, no minor increment
            // eps becomes 0 + 10 = 10
            expected_major = 9;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 2: eps=10, eps_delta_minor=20-5=15 >= 0, minor increments
            // eps becomes 10 + 10 - 5 = 15
            expected_major = 8;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 3: eps=15, eps_delta_minor=30-5=25 >= 0, minor increments
            // eps becomes 15 + 10 - 5 = 20
            expected_major = 7;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 4: eps=20, eps_delta_minor=40-5=35 >= 0, minor increments
            // eps becomes 20 + 10 - 5 = 25
            expected_major = 6;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 5: eps=25, eps_delta_minor=50-5=45 >= 0, minor increments
            // eps becomes 25 + 10 - 5 = 30
            expected_major = 5;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 6: eps=30, eps_delta_minor=60-5=55 >= 0, minor increments
            // eps becomes 30 + 10 - 5 = 35
            expected_major = 4;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 7: eps=35, eps_delta_minor=70-5=65 >= 0, minor increments
            // eps becomes 35 + 10 - 5 = 40
            expected_major = 3;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 8: eps=40, eps_delta_minor=80-5=75 >= 0, minor increments
            // eps becomes 40 + 10 - 5 = 45
            expected_major = 2;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 9: eps=45, eps_delta_minor=90-5=85 >= 0, minor increments
            // eps becomes 45 + 10 - 5 = 50
            expected_major = 1;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 10: eps=50, eps_delta_minor=100-5=95 >= 0, minor increments
            // eps becomes 50 + 10 - 5 = 55
            expected_major = 0;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete");
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Test 4: neg_slope_no_inc_minor - negative slope without minor increment
    task test_neg_slope_no_inc_minor;
        begin
            test_num = 4;
            $display("Starting test %0d: neg_slope_no_inc_minor", test_num);
            apply_reset;
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            // delta_major = 10, delta_minor = 5
            // eps starts at 0, eps_delta_minor = 2*eps - delta_minor
            // When eps_delta_minor < 0, no minor increment
            start_line(0, 10, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line");
            if (x_major_o !== 0) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 0 for y-major line");
            
            // Expected initial point: major=10, minor=0
            expected_major = 10;
            expected_minor = 0;
            expected_x_major = 0;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 1: eps=0, eps_delta_minor=-5 < 0, no minor increment
            // eps becomes 0 + 10 = 10
            expected_major = 9;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 2: eps=10, eps_delta_minor=20-5=15 >= 0, minor increments
            // eps becomes 10 + 10 - 5 = 15
            expected_major = 8;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 3: eps=15, eps_delta_minor=30-5=25 >= 0, minor increments
            // eps becomes 15 + 10 - 5 = 20
            expected_major = 7;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 4: eps=20, eps_delta_minor=40-5=35 >= 0, minor increments
            // eps becomes 20 + 10 - 5 = 25
            expected_major = 6;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 5: eps=25, eps_delta_minor=50-5=45 >= 0, minor increments
            // eps becomes 25 + 10 - 5 = 30
            expected_major = 5;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 6: eps=30, eps_delta_minor=60-5=55 >= 0, minor increments
            // eps becomes 30 + 10 - 5 = 35
            expected_major = 4;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 7: eps=35, eps_delta_minor=70-5=65 >= 0, minor increments
            // eps becomes 35 + 10 - 5 = 40
            expected_major = 3;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 8: eps=40, eps_delta_minor=80-5=75 >= 0, minor increments
            // eps becomes 40 + 10 - 5 = 45
            expected_major = 2;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 9: eps=45, eps_delta_minor=90-5=85 >= 0, minor increments
            // eps becomes 45 + 10 - 5 = 50
            expected_major = 1;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 10: eps=50, eps_delta_minor=100-5=95 >= 0, minor increments
            // eps becomes 50 + 10 - 5 = 55
            expected_major = 0;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete");
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_RASTER_STEP_NEG_SLOPE tests");
        
        test_neg_slope_y_major;
        test_neg_slope_x_major;
        test_neg_slope_inc_minor;
        test_neg_slope_no_inc_minor;
        
        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Simulation timeout");
    end

endmodule
