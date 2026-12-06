`timescale 1ns/1ps

module tb_REQ_LINE_PREP;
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
    reg [31:0] xdiff, ydiff;
    reg expected_x_major;
    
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
    
    // Task to start line drawing and check line_prep_state behavior
    task test_line_prep;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        input [31:0] test_id;
        reg [31:0] xdiff_local, ydiff_local;
        reg expected_x_major_local;
        begin
            // Calculate expected values
            xdiff_local = (x0 > x1) ? (x0 - x1) : (x1 - x0);
            ydiff_local = (y0 > y1) ? (y0 - y1) : (y1 - y0);
            
            if (xdiff_local > ydiff_local)
                expected_x_major_local = 1;
            else
                expected_x_major_local = 0;
            
            // Apply stimulus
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
            
            // Wait for line_prep_state to complete (2 clock cycles after draw_line_i)
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            
            // Check x_major_o
            if (x_major_o !== expected_x_major_local) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: x_major_o = %0b, expected %0b (xdiff=%0d, ydiff=%0d)", 
                       test_id, x_major_o, expected_x_major_local, xdiff_local, ydiff_local);
            end
            
            // Check busy_o is high during processing
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: busy_o should be high during line processing", test_id);
            end
            
            // Wait for line_state to complete
            @(posedge clk_i);
            #1;
            
            // Check that we're in raster_state (busy should still be high)
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: busy_o should remain high in raster_state", test_id);
            end
            
            // Wait for line to complete
            while (busy_o) begin
                @(posedge clk_i);
                #1;
            end
            
            // Reset for next test
            reset_dut();
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Initialize
        reset_dut();
        
        // Test 1: x_major_selected - |dx| > |dy|
        test_num = test_num + 1;
        $display("Running test %0d: x_major_selected", test_num);
        test_line_prep(16'sd100, 16'sd50, 16'sd200, 16'sd80, test_num);
        
        // Test 2: x_major_selected - negative slope
        test_num = test_num + 1;
        $display("Running test %0d: x_major_selected negative slope", test_num);
        test_line_prep(16'sd100, 16'sd80, 16'sd200, 16'sd50, test_num);
        
        // Test 3: x_major_selected - negative x direction
        test_num = test_num + 1;
        $display("Running test %0d: x_major_selected negative x", test_num);
        test_line_prep(16'sd200, 16'sd50, 16'sd100, 16'sd80, test_num);
        
        // Test 4: y_major_selected - |dy| > |dx|
        test_num = test_num + 1;
        $display("Running test %0d: y_major_selected", test_num);
        test_line_prep(16'sd50, 16'sd100, 16'sd80, 16'sd200, test_num);
        
        // Test 5: y_major_selected - negative slope
        test_num = test_num + 1;
        $display("Running test %0d: y_major_selected negative slope", test_num);
        test_line_prep(16'sd80, 16'sd200, 16'sd50, 16'sd100, test_num);
        
        // Test 6: y_major_selected - negative y direction
        test_num = test_num + 1;
        $display("Running test %0d: y_major_selected negative y", test_num);
        test_line_prep(16'sd50, 16'sd200, 16'sd80, 16'sd100, test_num);
        
        // Test 7: equal_axis_deltas - |dx| == |dy| (should select y_major)
        test_num = test_num + 1;
        $display("Running test %0d: equal_axis_deltas", test_num);
        test_line_prep(16'sd100, 16'sd100, 16'sd200, 16'sd200, test_num);
        
        // Test 8: equal_axis_deltas - negative slope
        test_num = test_num + 1;
        $display("Running test %0d: equal_axis_deltas negative slope", test_num);
        test_line_prep(16'sd100, 16'sd200, 16'sd200, 16'sd100, test_num);
        
        // Test 9: equal_axis_deltas - both negative direction
        test_num = test_num + 1;
        $display("Running test %0d: equal_axis_deltas both negative", test_num);
        test_line_prep(16'sd200, 16'sd200, 16'sd100, 16'sd100, test_num);
        
        // Test 10: zero length line (xdiff == ydiff == 0)
        test_num = test_num + 1;
        $display("Running test %0d: zero length line", test_num);
        test_line_prep(16'sd100, 16'sd100, 16'sd100, 16'sd100, test_num);
        
        // Test 11: x_major with large values
        test_num = test_num + 1;
        $display("Running test %0d: x_major large values", test_num);
        test_line_prep(16'sd-32768, 16'sd-32768, 16'sd32767, 16'sd0, test_num);
        
        // Test 12: y_major with large values
        test_num = test_num + 1;
        $display("Running test %0d: y_major large values", test_num);
        test_line_prep(16'sd-32768, 16'sd-32768, 16'sd0, 16'sd32767, test_num);
        
        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LINE_PREP] Simulation timeout");
    end
    
endmodule
