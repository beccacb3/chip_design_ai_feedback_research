`timescale 1ns/1ps

module tb_REQ_WAIT_STATE;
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
        .x_major_o(x_major_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .valid_o(valid_o)
    );
    
    // Testbench signals
    integer test_num;
    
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
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check wait state behavior
    task check_wait_state;
        input [point_width-1:0] x0;
        input [point_width-1:0] y0;
        input [point_width-1:0] x1;
        input [point_width-1:0] y1;
        input exp_x_major;
        input [point_width-1:0] exp_major;
        input [point_width-1:0] exp_minor;
        input exp_valid;
        input exp_busy;
        input [point_width-1:0] exp_xdiff;
        input [point_width-1:0] exp_ydiff;
        input [point_width-1:0] exp_left_x;
        input [point_width-1:0] exp_left_y;
        input [point_width-1:0] exp_right_x;
        input [point_width-1:0] exp_right_y;
        input [point_width-1:0] exp_delta_major;
        input [point_width-1:0] exp_delta_minor;
        input exp_minor_slope_positive;
        input [point_width-1:0] exp_major_goal;
        input [1:0] exp_state;
        begin
            // Check wait state behavior before draw
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait state");
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait state");
            
            // Assert draw_line_i
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Check transition to line_prep_state
            if (busy_o !== exp_busy)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o mismatch: expected %0d, got %0d", exp_busy, busy_o);
            if (valid_o !== exp_valid)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o mismatch: expected %0d, got %0d", exp_valid, valid_o);
            
            // Check x_major_o
            if (x_major_o !== exp_x_major)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected %0d, got %0d", exp_x_major, x_major_o);
            
            // Check major_o and minor_o
            if (major_o !== exp_major)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch: expected %0d, got %0d", exp_major, major_o);
            if (minor_o !== exp_minor)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch: expected %0d, got %0d", exp_minor, minor_o);
            
            // Check internal signals via DUT hierarchy
            if (dut.xdiff !== exp_xdiff)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] xdiff mismatch: expected %0d, got %0d", exp_xdiff, dut.xdiff);
            if (dut.ydiff !== exp_ydiff)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] ydiff mismatch: expected %0d, got %0d", exp_ydiff, dut.ydiff);
            if (dut.left_pixel_x !== exp_left_x)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] left_pixel_x mismatch: expected %0d, got %0d", exp_left_x, dut.left_pixel_x);
            if (dut.left_pixel_y !== exp_left_y)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] left_pixel_y mismatch: expected %0d, got %0d", exp_left_y, dut.left_pixel_y);
            if (dut.right_pixel_x !== exp_right_x)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] right_pixel_x mismatch: expected %0d, got %0d", exp_right_x, dut.right_pixel_x);
            if (dut.right_pixel_y !== exp_right_y)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] right_pixel_y mismatch: expected %0d, got %0d", exp_right_y, dut.right_pixel_y);
            if (dut.delta_major !== exp_delta_major)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] delta_major mismatch: expected %0d, got %0d", exp_delta_major, dut.delta_major);
            if (dut.delta_minor !== exp_delta_minor)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] delta_minor mismatch: expected %0d, got %0d", exp_delta_minor, dut.delta_minor);
            if (dut.minor_slope_positive !== exp_minor_slope_positive)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_slope_positive mismatch: expected %0d, got %0d", exp_minor_slope_positive, dut.minor_slope_positive);
            if (dut.major_goal !== exp_major_goal)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] major_goal mismatch: expected %0d, got %0d", exp_major_goal, dut.major_goal);
            if (dut.state !== exp_state)
                $fatal(1, "FAIL: [REQ_WAIT_STATE] state mismatch: expected %0d, got %0d", exp_state, dut.state);
        end
    endtask
    
    // Test 1: draw_started - basic line drawing start
    task test_draw_started;
        begin
            test_num = 1;
            apply_reset;
            
            // Line from (0,0) to (10,5) - x-major, positive slope
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            
            check_wait_state(
                0, 0, 10, 5,          // inputs
                1,                     // exp_x_major
                0, 0,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                10, 5,                 // exp_xdiff, exp_ydiff
                0, 0, 10, 5,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 5,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state (line_prep_state)
            );
            
            apply_reset;
        end
    endtask
    
    // Test 2: x_reversed - x coordinates reversed
    task test_x_reversed;
        begin
            test_num = 2;
            apply_reset;
            
            // Line from (10,0) to (0,5) - x-major, reversed
            pixel0_x_i = 10;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 5;
            
            check_wait_state(
                10, 0, 0, 5,          // inputs
                1,                     // exp_x_major
                0, 0,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                10, 5,                 // exp_xdiff, exp_ydiff
                0, 0, 10, 5,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 5,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Test 3: x_normal - normal x direction
    task test_x_normal;
        begin
            test_num = 3;
            apply_reset;
            
            // Line from (0,0) to (10,0) - horizontal line
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 0;
            
            check_wait_state(
                0, 0, 10, 0,          // inputs
                1,                     // exp_x_major
                0, 0,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                10, 0,                 // exp_xdiff, exp_ydiff
                0, 0, 10, 0,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 0,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Test 4: y_reversed - y coordinates reversed
    task test_y_reversed;
        begin
            test_num = 4;
            apply_reset;
            
            // Line from (0,10) to (5,0) - y-major, reversed
            pixel0_x_i = 0;
            pixel0_y_i = 10;
            pixel1_x_i = 5;
            pixel1_y_i = 0;
            
            check_wait_state(
                0, 10, 5, 0,          // inputs
                0,                     // exp_x_major (y-major)
                0, 0,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                5, 10,                 // exp_xdiff, exp_ydiff
                0, 0, 5, 10,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 5,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Test 5: y_normal - normal y direction
    task test_y_normal;
        begin
            test_num = 5;
            apply_reset;
            
            // Line from (0,0) to (5,10) - y-major, normal
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 5;
            pixel1_y_i = 10;
            
            check_wait_state(
                0, 0, 5, 10,          // inputs
                0,                     // exp_x_major (y-major)
                0, 0,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                5, 10,                 // exp_xdiff, exp_ydiff
                0, 0, 5, 10,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 5,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Test 6: horizontal_line - horizontal line
    task test_horizontal_line;
        begin
            test_num = 6;
            apply_reset;
            
            // Horizontal line from (0,5) to (10,5)
            pixel0_x_i = 0;
            pixel0_y_i = 5;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            
            check_wait_state(
                0, 5, 10, 5,          // inputs
                1,                     // exp_x_major
                0, 5,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                10, 0,                 // exp_xdiff, exp_ydiff
                0, 5, 10, 5,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 0,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Test 7: vertical_line - vertical line
    task test_vertical_line;
        begin
            test_num = 7;
            apply_reset;
            
            // Vertical line from (5,0) to (5,10)
            pixel0_x_i = 5;
            pixel0_y_i = 0;
            pixel1_x_i = 5;
            pixel1_y_i = 10;
            
            check_wait_state(
                5, 0, 5, 10,          // inputs
                0,                     // exp_x_major (y-major)
                5, 0,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                0, 10,                 // exp_xdiff, exp_ydiff
                5, 0, 5, 10,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                10, 0,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                10,                    // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Test 8: single_point - single point line
    task test_single_point;
        begin
            test_num = 8;
            apply_reset;
            
            // Single point at (3,3)
            pixel0_x_i = 3;
            pixel0_y_i = 3;
            pixel1_x_i = 3;
            pixel1_y_i = 3;
            
            check_wait_state(
                3, 3, 3, 3,          // inputs
                1,                     // exp_x_major
                3, 3,                  // exp_major, exp_minor
                0, 1,                  // exp_valid, exp_busy
                0, 0,                 // exp_xdiff, exp_ydiff
                3, 3, 3, 3,          // exp_left_x, exp_left_y, exp_right_x, exp_right_y
                0, 0,                 // exp_delta_major, exp_delta_minor
                1,                     // exp_minor_slope_positive
                3,                     // exp_major_goal
                1                      // exp_state
            );
            
            apply_reset;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_WAIT_STATE tests...");
        
        test_draw_started;
        test_x_reversed;
        test_x_normal;
        test_y_reversed;
        test_y_normal;
        test_horizontal_line;
        test_vertical_line;
        test_single_point;
        
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end
    
endmodule
