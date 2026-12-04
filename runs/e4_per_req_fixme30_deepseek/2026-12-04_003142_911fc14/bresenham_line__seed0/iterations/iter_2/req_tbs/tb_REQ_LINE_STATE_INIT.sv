`timescale 1ns/1ps

module tb_REQ_LINE_STATE_INIT;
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test variables
    integer test_num;
    
    // Task to check line_state outputs
    task check_line_state;
        input [31:0] test_id;
        input expected_x_major_in;
        input signed [point_width-1:0] exp_major;
        input signed [point_width-1:0] exp_minor;
        input signed [point_width-1:0] exp_goal;
        input exp_valid;
        input exp_busy;
        begin
            // Sample outputs after line_state is entered
            #1;
            if (x_major_o !== expected_x_major_in) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: x_major_o mismatch. Expected %0b, got %0b", 
                       test_id, expected_x_major_in, x_major_o);
            end
            if (major_o !== exp_major) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: major_o mismatch. Expected %0d, got %0d", 
                       test_id, exp_major, major_o);
            end
            if (minor_o !== exp_minor) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: minor_o mismatch. Expected %0d, got %0d", 
                       test_id, exp_minor, minor_o);
            end
            if (busy_o !== exp_busy) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: busy_o mismatch. Expected %0b, got %0b", 
                       test_id, exp_busy, busy_o);
            end
            if (valid_o !== exp_valid) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: valid_o mismatch. Expected %0b, got %0b", 
                       test_id, exp_valid, valid_o);
            end
            // Check transition to raster_state
            @(posedge clk_i);
            #1;
            if (busy_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Test %0d: Module did not transition to raster_state", test_id);
            end
        end
    endtask
    
    // Task to setup and trigger line drawing
    task setup_and_draw;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        begin
            // Setup inputs
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            draw_line_i = 1'b1;
            read_pixel_i = 1'b0;
            // Wait for clock edge
            @(posedge clk_i);
            #1;
            draw_line_i = 1'b0;
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1'b1;
            @(posedge clk_i);
            #1;
            rst_i = 1'b0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to wait for line_state
    task wait_for_line_state;
        begin
            // Wait for line_prep_state to complete (2 clock cycles after draw)
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            // Now in line_state, sample outputs
        end
    endtask
    
    // Test 1: x_major_init - X major axis, left pixel inside screen
    task test_x_major_inside;
        begin
            test_num = 1;
            $display("Running Test %0d: x_major_init with left_inside", test_num);
            
            reset_dut;
            
            // Setup: Line from (2.5, 1.5) to (10.5, 5.5)
            // X major since |dx| > |dy|
            setup_and_draw(2.5, 1.5, 10.5, 5.5);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, 16'sd2, 16'sd1, 16'sd10, 1'b1, 1'b1);
        end
    endtask
    
    // Test 2: x_major_init - X major axis, left pixel outside screen
    task test_x_major_outside;
        begin
            test_num = 2;
            $display("Running Test %0d: x_major_init with left_outside", test_num);
            
            reset_dut;
            
            // Setup: Line from (-5.5, 1.5) to (10.5, 5.5)
            // X major since |dx| > |dy|
            setup_and_draw(-5.5, 1.5, 10.5, 5.5);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, -16'sd6, 16'sd1, 16'sd10, 1'b0, 1'b1);
        end
    endtask
    
    // Test 3: y_major_init - Y major axis, left pixel inside screen
    task test_y_major_inside;
        begin
            test_num = 3;
            $display("Running Test %0d: y_major_init with left_inside", test_num);
            
            reset_dut;
            
            // Setup: Line from (1.5, 2.5) to (5.5, 10.5)
            // Y major since |dy| > |dx|
            setup_and_draw(1.5, 2.5, 5.5, 10.5);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, 16'sd2, 16'sd1, 16'sd10, 1'b1, 1'b1);
        end
    endtask
    
    // Test 4: y_major_init - Y major axis, left pixel outside screen
    task test_y_major_outside;
        begin
            test_num = 4;
            $display("Running Test %0d: y_major_init with left_outside", test_num);
            
            reset_dut;
            
            // Setup: Line from (1.5, -5.5) to (5.5, 10.5)
            // Y major since |dy| > |dx|
            setup_and_draw(1.5, -5.5, 5.5, 10.5);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, -16'sd6, 16'sd1, 16'sd10, 1'b0, 1'b1);
        end
    endtask
    
    // Test 5: Edge case - x_major with negative coordinates
    task test_x_major_negative;
        begin
            test_num = 5;
            $display("Running Test %0d: x_major_init with negative coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (-10.5, -5.5) to (-2.5, -1.5)
            // X major since |dx| > |dy|
            setup_and_draw(-10.5, -5.5, -2.5, -1.5);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, -16'sd11, -16'sd6, -16'sd3, 1'b0, 1'b1);
        end
    endtask
    
    // Test 6: Edge case - y_major with negative coordinates
    task test_y_major_negative;
        begin
            test_num = 6;
            $display("Running Test %0d: y_major_init with negative coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (-5.5, -10.5) to (-1.5, -2.5)
            // Y major since |dy| > |dx|
            setup_and_draw(-5.5, -10.5, -1.5, -2.5);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, -16'sd11, -16'sd6, -16'sd3, 1'b0, 1'b1);
        end
    endtask
    
    // Test 7: Edge case - x_major with zero coordinates
    task test_x_major_zero;
        begin
            test_num = 7;
            $display("Running Test %0d: x_major_init with zero coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (0.0, 0.0) to (5.0, 2.0)
            // X major since |dx| > |dy|
            setup_and_draw(0.0, 0.0, 5.0, 2.0);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b1, 16'sd0, 16'sd0, 16'sd5, 1'b1, 1'b1);
        end
    endtask
    
    // Test 8: Edge case - y_major with zero coordinates
    task test_y_major_zero;
        begin
            test_num = 8;
            $display("Running Test %0d: y_major_init with zero coordinates", test_num);
            
            reset_dut;
            
            // Setup: Line from (0.0, 0.0) to (2.0, 5.0)
            // Y major since |dy| > |dx|
            setup_and_draw(0.0, 0.0, 2.0, 5.0);
            
            // Wait for line_state
            wait_for_line_state;
            
            // Check line_state outputs
            check_line_state(test_num, 1'b0, 16'sd0, 16'sd0, 16'sd5, 1'b1, 1'b1);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        rst_i = 0;
        
        // Wait for reset
        @(posedge clk_i);
        #1;
        
        // Run all tests
        test_x_major_inside;
        test_x_major_outside;
        test_y_major_inside;
        test_y_major_outside;
        test_x_major_negative;
        test_y_major_negative;
        test_x_major_zero;
        test_y_major_zero;
        
        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Simulation timeout");
    end
    
endmodule
