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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test state
    integer test_num;
    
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
    
    // Task to start line drawing and wait for line_state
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
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            // Wait for line_state
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check line_state outputs
    task check_line_state;
        input expected_x_major;
        input signed [point_width-1:0] expected_major;
        input signed [point_width-1:0] expected_minor;
        input expected_valid;
        input [255:0] test_name;
        begin
            if (x_major_o !== expected_x_major) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_x_major, x_major_o);
            end
            if (major_o !== expected_major) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_major, major_o);
            end
            if (minor_o !== expected_minor) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_minor, minor_o);
            end
            if (valid_o !== expected_valid) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_valid, valid_o);
            end
            if (busy_o !== 1) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high in line_state", test_name);
            end
        end
    endtask
    
    // Test 1: x_major_init with left pixel inside screen
    task test_x_major_inside;
        begin
            reset_dut();
            // Line from (2.5, 3.25) to (10.75, 7.5) - x major, left inside
            start_line(2.5, 3.25, 10.75, 7.5);
            check_line_state(1, 2, 3, 1, "x_major_inside");
            // Check transition to raster_state by checking next clock
            @(posedge clk_i);
            #1;
            if (busy_o !== 1) begin
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_inside: should still be busy in raster_state");
            end
        end
    endtask
    
    // Test 2: x_major_init with left pixel outside screen
    task test_x_major_outside;
        begin
            reset_dut();
            // Line from (-5.5, 3.25) to (10.75, 7.5) - x major, left outside
            start_line(-5.5, 3.25, 10.75, 7.5);
            check_line_state(1, -5, 3, 0, "x_major_outside");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 3: y_major_init with left pixel inside screen
    task test_y_major_inside;
        begin
            reset_dut();
            // Line from (3.25, 2.5) to (7.5, 10.75) - y major, left inside
            start_line(3.25, 2.5, 7.5, 10.75);
            check_line_state(0, 2, 3, 1, "y_major_inside");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 4: y_major_init with left pixel outside screen
    task test_y_major_outside;
        begin
            reset_dut();
            // Line from (3.25, -5.5) to (7.5, 10.75) - y major, left outside
            start_line(3.25, -5.5, 7.5, 10.75);
            check_line_state(0, -5, 3, 0, "y_major_outside");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 5: x_major with negative coordinates
    task test_x_major_negative;
        begin
            reset_dut();
            // Line from (-10.5, -5.25) to (-2.75, -1.5) - x major, left inside
            start_line(-10.5, -5.25, -2.75, -1.5);
            check_line_state(1, -10, -5, 1, "x_major_negative");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 6: y_major with negative coordinates
    task test_y_major_negative;
        begin
            reset_dut();
            // Line from (-5.25, -10.5) to (-1.5, -2.75) - y major, left inside
            start_line(-5.25, -10.5, -1.5, -2.75);
            check_line_state(0, -10, -5, 1, "y_major_negative");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 7: x_major with exact integer coordinates
    task test_x_major_integer;
        begin
            reset_dut();
            // Line from (3, 4) to (8, 6) - x major, exact integers
            start_line(3, 4, 8, 6);
            check_line_state(1, 3, 4, 1, "x_major_integer");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 8: y_major with exact integer coordinates
    task test_y_major_integer;
        begin
            reset_dut();
            // Line from (4, 3) to (6, 8) - y major, exact integers
            start_line(4, 3, 6, 8);
            check_line_state(0, 3, 4, 1, "y_major_integer");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 9: x_major with left pixel at screen boundary (0)
    task test_x_major_boundary;
        begin
            reset_dut();
            // Line from (0, 0) to (5, 3) - x major, left at boundary
            start_line(0, 0, 5, 3);
            check_line_state(1, 0, 0, 1, "x_major_boundary");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 10: y_major with left pixel at screen boundary (0)
    task test_y_major_boundary;
        begin
            reset_dut();
            // Line from (0, 0) to (3, 5) - y major, left at boundary
            start_line(0, 0, 3, 5);
            check_line_state(0, 0, 0, 1, "y_major_boundary");
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_LINE_STATE_INIT tests...");
        
        test_x_major_inside();
        test_num = test_num + 1;
        $display("Test %0d: x_major_inside passed", test_num);
        
        test_x_major_outside();
        test_num = test_num + 1;
        $display("Test %0d: x_major_outside passed", test_num);
        
        test_y_major_inside();
        test_num = test_num + 1;
        $display("Test %0d: y_major_inside passed", test_num);
        
        test_y_major_outside();
        test_num = test_num + 1;
        $display("Test %0d: y_major_outside passed", test_num);
        
        test_x_major_negative();
        test_num = test_num + 1;
        $display("Test %0d: x_major_negative passed", test_num);
        
        test_y_major_negative();
        test_num = test_num + 1;
        $display("Test %0d: y_major_negative passed", test_num);
        
        test_x_major_integer();
        test_num = test_num + 1;
        $display("Test %0d: x_major_integer passed", test_num);
        
        test_y_major_integer();
        test_num = test_num + 1;
        $display("Test %0d: y_major_integer passed", test_num);
        
        test_x_major_boundary();
        test_num = test_num + 1;
        $display("Test %0d: x_major_boundary passed", test_num);
        
        test_y_major_boundary();
        test_num = test_num + 1;
        $display("Test %0d: y_major_boundary passed", test_num);
        
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Testbench timeout");
    end

endmodule
