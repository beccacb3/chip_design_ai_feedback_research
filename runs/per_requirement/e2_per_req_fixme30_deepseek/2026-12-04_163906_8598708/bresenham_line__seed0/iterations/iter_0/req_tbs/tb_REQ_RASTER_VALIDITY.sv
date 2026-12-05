`timescale 1ns/1ps

module tb_REQ_RASTER_VALIDITY;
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
    int test_count;
    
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
    
    // Task to start a line
    task start_line(input signed [point_width-1:-subpixel_width] x0,
                   input signed [point_width-1:-subpixel_width] y0,
                   input signed [point_width-1:-subpixel_width] x1,
                   input signed [point_width-1:-subpixel_width] y1);
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
    endtask
    
    // Task to wait for raster state
    task wait_for_raster();
        // Wait for busy to go high (line started)
        wait(busy_o == 1);
        // Wait through prep and line states (2 cycles)
        repeat(2) @(posedge clk_i);
        #1;
    endtask
    
    // Task to check valid_o behavior
    task check_valid(input logic expected_valid, input string scenario);
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %s: valid_o = %b, expected %b", 
                   scenario, valid_o, expected_valid);
        end
    endtask
    
    // Task to check previously_outside_screen behavior
    task check_prev_outside(input logic expected_prev_outside, input string scenario);
        // Check via next cycle behavior
        // If previous was outside and no read, valid should be 1
        // If previous was inside and no read, valid should be 0
        // This is checked in the next valid check
    endtask
    
    // Test 1: read_inside - read requested, point inside screen
    task test_read_inside();
        string scenario = "read_inside";
        // Use a line that stays inside screen
        // Start at (0,0), end at (5,3) - all points inside
        start_line(0, 0, 5, 3);
        wait_for_raster();
        
        // First point should be valid (inside screen)
        check_valid(1, scenario);
        
        // Read next point - should be valid
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        check_valid(1, scenario);
        
        // Continue reading until line complete
        while (busy_o) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Points should be valid (inside screen)
            check_valid(1, scenario);
        end
    endtask
    
    // Test 2: read_outside - read requested, point outside screen
    task test_read_outside();
        string scenario = "read_outside";
        // Use a line that goes outside screen
        // Start at (0,0), end at (20,10) - some points will be outside
        start_line(0, 0, 20, 10);
        wait_for_raster();
        
        // Read through all points
        while (busy_o) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Check if point is outside screen (major > 15 or major < 0)
            if (major_o > 15 || major_o < 0) begin
                check_valid(0, scenario);
            end else begin
                check_valid(1, scenario);
            end
        end
    endtask
    
    // Test 3: prev_outside - previous point was outside screen
    task test_prev_outside();
        string scenario = "prev_outside";
        // Use a line that goes outside then comes back inside
        // Start at (0,0), end at (20,0) - goes outside then comes back
        start_line(0, 0, 20, 0);
        wait_for_raster();
        
        // Read through all points
        logic prev_was_outside = 0;
        while (busy_o) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            
            // Check current point
            logic current_outside = (major_o > 15 || major_o < 0);
            
            // If previous was outside, valid should be 1 regardless of read
            if (prev_was_outside) begin
                check_valid(1, scenario);
            end else if (current_outside) begin
                check_valid(0, scenario);
            end else begin
                check_valid(1, scenario);
            end
            
            prev_was_outside = current_outside;
        end
    endtask
    
    // Test 4: prev_inside - previous point was inside screen
    task test_prev_inside();
        string scenario = "prev_inside";
        // Use a line that stays inside screen
        start_line(0, 0, 5, 3);
        wait_for_raster();
        
        // First point should be valid
        check_valid(1, scenario);
        
        // Read next point without read - should be invalid
        @(posedge clk_i);
        #1;
        check_valid(0, scenario);
        
        // Read with read - should be valid
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        check_valid(1, scenario);
    endtask
    
    // Test 5: read_not_requested - no read requested
    task test_read_not_requested();
        string scenario = "read_not_requested";
        // Use a line that stays inside screen
        start_line(0, 0, 5, 3);
        wait_for_raster();
        
        // First point should be valid
        check_valid(1, scenario);
        
        // Don't request read - next point should be invalid
        @(posedge clk_i);
        #1;
        check_valid(0, scenario);
        
        // Don't request read again - should still be invalid
        @(posedge clk_i);
        #1;
        check_valid(0, scenario);
        
        // Now request read - should be valid
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        check_valid(1, scenario);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize
        reset_dut();
        
        // Run all tests
        test_read_inside();
        test_count++;
        $display("Test read_inside completed");
        
        reset_dut();
        test_read_outside();
        test_count++;
        $display("Test read_outside completed");
        
        reset_dut();
        test_prev_outside();
        test_count++;
        $display("Test prev_outside completed");
        
        reset_dut();
        test_prev_inside();
        test_count++;
        $display("Test prev_inside completed");
        
        reset_dut();
        test_read_not_requested();
        test_count++;
        $display("Test read_not_requested completed");
        
        // All tests passed
        $display("PASS: [REQ_RASTER_VALIDITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Test timeout");
    end

endmodule
