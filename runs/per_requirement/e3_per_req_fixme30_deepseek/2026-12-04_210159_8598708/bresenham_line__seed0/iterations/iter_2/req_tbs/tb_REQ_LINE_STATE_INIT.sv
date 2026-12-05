`timescale 1ns/1ps

module tb_REQ_LINE_STATE_INIT;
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
    reg signed [point_width-1:0] expected_major;
    reg signed [point_width-1:0] expected_minor;
    reg signed [point_width-1:0] expected_major_goal;
    reg expected_valid;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Function to convert real to fixed-point
    function signed [point_width-1:-subpixel_width] to_fixed;
        input real val;
        begin
            to_fixed = $rtoi(val * (1 << subpixel_width));
        end
    endfunction
    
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
    
    // Task to wait for line_state
    task wait_for_line_state;
        begin
            // Wait for draw_line_i to be accepted
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for line_prep_state (1 cycle)
            @(posedge clk_i);
            #1;
            
            // Now should be in line_state
            // Wait one more cycle for line_state to complete
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check line_state outputs
    task check_line_state;
        input signed [point_width-1:0] exp_major;
        input signed [point_width-1:0] exp_minor;
        input signed [point_width-1:0] exp_major_goal;
        input exp_valid;
        input integer scenario_id;
        begin
            // Check major_o
            if (major_o !== exp_major) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: major_o = %0d, expected %0d", 
                       scenario_id, major_o, exp_major);
            end
            
            // Check minor_o
            if (minor_o !== exp_minor) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: minor_o = %0d, expected %0d", 
                       scenario_id, minor_o, exp_minor);
            end
            
            // Check busy_o
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: busy_o not set high", scenario_id);
            end
            
            // Check valid_o
            if (valid_o !== exp_valid) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: valid_o = %0b, expected %0b", 
                       scenario_id, valid_o, exp_valid);
            end
            
            // Check x_major_o based on scenario
            if (scenario_id == 1 || scenario_id == 3 || scenario_id == 4) begin
                if (!x_major_o) begin
                    $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: x_major_o not set", scenario_id);
                end
            end else if (scenario_id == 2) begin
                if (x_major_o) begin
                    $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: x_major_o should be 0", scenario_id);
                end
            end
        end
    endtask
    
    // Test 1: x_major_init - line with x as major axis
    task test_x_major_init;
        begin
            test_num = 1;
            reset_dut();
            
            // Set up line from (1.5, 2.25) to (5.75, 3.5)
            // xdiff = 4.25, ydiff = 1.25, so x is major
            pixel0_x_i = to_fixed(1.5);
            pixel0_y_i = to_fixed(2.25);
            pixel1_x_i = to_fixed(5.75);
            pixel1_y_i = to_fixed(3.5);
            
            wait_for_line_state();
            
            // Expected: major_o = int(1.5) = 1, minor_o = int(2.25) = 2
            // major_goal = int(5.75) = 5, valid = 1 (inside screen)
            check_line_state(16'sd1, 16'sd2, 16'sd5, 1'b1, 1);
            
            $display("Test %0d (x_major_init) passed", test_num);
        end
    endtask
    
    // Test 2: y_major_init - line with y as major axis
    task test_y_major_init;
        begin
            test_num = 2;
            reset_dut();
            
            // Set up line from (2.25, 1.5) to (3.5, 5.75)
            // xdiff = 1.25, ydiff = 4.25, so y is major
            pixel0_x_i = to_fixed(2.25);
            pixel0_y_i = to_fixed(1.5);
            pixel1_x_i = to_fixed(3.5);
            pixel1_y_i = to_fixed(5.75);
            
            wait_for_line_state();
            
            // Expected: major_o = int(1.5) = 1, minor_o = int(2.25) = 2
            // major_goal = int(5.75) = 5, valid = 1 (inside screen)
            check_line_state(16'sd1, 16'sd2, 16'sd5, 1'b1, 2);
            
            $display("Test %0d (y_major_init) passed", test_num);
        end
    endtask
    
    // Test 3: left_inside - left pixel is inside screen
    task test_left_inside;
        begin
            test_num = 3;
            reset_dut();
            
            // Set up line from (3.5, 4.25) to (8.75, 6.5)
            // Both points inside screen (assuming screen is large)
            pixel0_x_i = to_fixed(3.5);
            pixel0_y_i = to_fixed(4.25);
            pixel1_x_i = to_fixed(8.75);
            pixel1_y_i = to_fixed(6.5);
            
            wait_for_line_state();
            
            // Expected: major_o = int(3.5) = 3, minor_o = int(4.25) = 4
            // major_goal = int(8.75) = 8, valid = 1 (inside screen)
            check_line_state(16'sd3, 16'sd4, 16'sd8, 1'b1, 3);
            
            $display("Test %0d (left_inside) passed", test_num);
        end
    endtask
    
    // Test 4: left_outside - left pixel is outside screen
    task test_left_outside;
        begin
            test_num = 4;
            reset_dut();
            
            // Set up line from (-5.5, 2.25) to (3.75, 5.5)
            // Left pixel is outside screen (negative x)
            pixel0_x_i = to_fixed(-5.5);
            pixel0_y_i = to_fixed(2.25);
            pixel1_x_i = to_fixed(3.75);
            pixel1_y_i = to_fixed(5.5);
            
            wait_for_line_state();
            
            // Expected: major_o = int(-5.5) = -6, minor_o = int(2.25) = 2
            // major_goal = int(3.75) = 3, valid = 0 (outside screen)
            check_line_state(-16'sd6, 16'sd2, 16'sd3, 1'b0, 4);
            
            $display("Test %0d (left_outside) passed", test_num);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_x_major_init();
        test_y_major_init();
        test_left_inside();
        test_left_outside();
        
        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Testbench timeout");
    end
    
endmodule
