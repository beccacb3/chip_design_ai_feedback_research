`timescale 1ns/1ps

module tb_bresenham_line;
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
    
    // Testbench variables
    integer test_num = 0;
    integer pixel_count;
    integer expected_major, expected_minor;
    integer x0, y0, x1, y1;
    integer xdiff, ydiff;
    integer delta_major, delta_minor;
    integer eps;
    integer major_goal;
    integer major, minor;
    bit minor_slope_positive;
    bit x_major;
    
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
    
    // Task to start line drawing and wait for DUT to be ready
    task start_line;
        input integer x0_in, y0_in, x1_in, y1_in;
        begin
            pixel0_x_i = x0_in;
            pixel0_y_i = y0_in;
            pixel1_x_i = x1_in;
            pixel1_y_i = y1_in;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for busy to go high (DUT enters line_prep_state)
            wait(busy_o === 1);
            #1;
            
            // Wait for DUT to pass through line_prep_state and line_state
            // to reach raster_state where first pixel is ready
            repeat(3) begin
                @(posedge clk_i);
                #1;
            end
        end
    endtask
    
    // Task to read next pixel with proper timing
    task read_next_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Wait for DUT to process the read request and update outputs
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Function to calculate expected Bresenham line
    function void calculate_expected_line;
        input integer x0_in, y0_in, x1_in, y1_in;
        begin
            x0 = x0_in;
            y0 = y0_in;
            x1 = x1_in;
            y1 = y1_in;
            
            xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
            ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
            
            if (xdiff >= ydiff) begin
                x_major = 1;
                delta_major = xdiff;
                delta_minor = ydiff;
                major_goal = x1;
                if (x0 <= x1) begin
                    major = x0;
                    minor = y0;
                    minor_slope_positive = (y1 >= y0);
                end else begin
                    major = x1;
                    minor = y1;
                    minor_slope_positive = (y0 >= y1);
                end
            end else begin
                x_major = 0;
                delta_major = ydiff;
                delta_minor = xdiff;
                major_goal = y1;
                if (y0 <= y1) begin
                    major = y0;
                    minor = x0;
                    minor_slope_positive = (x1 >= x0);
                end else begin
                    major = y1;
                    minor = x1;
                    minor_slope_positive = (x0 >= x1);
                end
            end
            
            eps = 0;
            pixel_count = 0;
        end
    endfunction
    
    // Function to get next expected pixel
    function void get_next_expected_pixel;
        begin
            if (pixel_count == 0) begin
                // First pixel
                expected_major = major;
                expected_minor = minor;
                pixel_count = 1;
            end else begin
                // Subsequent pixels
                if (major == major_goal) begin
                    expected_major = -1; // Signal end
                    expected_minor = -1;
                end else begin
                    eps = eps + delta_minor;
                    if ((eps * 2) >= delta_major) begin
                        if (minor_slope_positive)
                            minor = minor + 1;
                        else
                            minor = minor - 1;
                        eps = eps - delta_major;
                    end
                    major = major + 1;
                    expected_major = major;
                    expected_minor = minor;
                    pixel_count = pixel_count + 1;
                end
            end
        end
    endfunction
    
    // Test 1: Reset state
    task test_reset;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Reset state", test_num);
            reset_dut;
            if (busy_o !== 0) $fatal(1, "FAIL: busy_o should be 0 after reset");
            if (valid_o !== 0) $fatal(1, "FAIL: valid_o should be 0 after reset");
            if (x_major_o !== 0) $fatal(1, "FAIL: x_major_o should be 0 after reset");
        end
    endtask
    
    // Test 2: Horizontal line (x-major, positive slope)
    task test_horizontal_line;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Horizontal line (0,0) to (5,0)", test_num);
            reset_dut;
            calculate_expected_line(0, 0, 5, 0);
            start_line(0, 0, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) $fatal(1, "FAIL: busy_o should be high after draw_line_i");
            if (!x_major_o) $fatal(1, "FAIL: x_major_o should be high for horizontal line");
            
            // Read all pixels
            for (int i = 0; i < 6; i++) begin
                get_next_expected_pixel;
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o !== expected_major) 
                    $fatal(1, "FAIL: major_o mismatch at pixel %0d: got %0d, expected %0d", i, major_o, expected_major);
                if (minor_o !== expected_minor) 
                    $fatal(1, "FAIL: minor_o mismatch at pixel %0d: got %0d, expected %0d", i, minor_o, expected_minor);
            end
            
            // Check end of line
            read_next_pixel;
            if (valid_o) $fatal(1, "FAIL: valid_o should be low after line complete");
            if (busy_o) $fatal(1, "FAIL: busy_o should be low after line complete");
        end
    endtask
    
    // Test 3: Vertical line (y-major)
    task test_vertical_line;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Vertical line (2,0) to (2,4)", test_num);
            reset_dut;
            calculate_expected_line(2, 0, 2, 4);
            start_line(2, 0, 2, 4);
            
            if (!busy_o) $fatal(1, "FAIL: busy_o should be high after draw_line_i");
            if (x_major_o) $fatal(1, "FAIL: x_major_o should be low for vertical line");
            
            for (int i = 0; i < 5; i++) begin
                get_next_expected_pixel;
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o !== expected_major) 
                    $fatal(1, "FAIL: major_o mismatch at pixel %0d: got %0d, expected %0d", i, major_o, expected_major);
                if (minor_o !== expected_minor) 
                    $fatal(1, "FAIL: minor_o mismatch at pixel %0d: got %0d, expected %0d", i, minor_o, expected_minor);
            end
            
            read_next_pixel;
            if (valid_o) $fatal(1, "FAIL: valid_o should be low after line complete");
            if (busy_o) $fatal(1, "FAIL: busy_o should be low after line complete");
        end
    endtask
    
    // Test 4: Diagonal line with positive slope
    task test_diagonal_positive;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Diagonal line (0,0) to (4,3)", test_num);
            reset_dut;
            calculate_expected_line(0, 0, 4, 3);
            start_line(0, 0, 4, 3);
            
            if (!x_major_o) $fatal(1, "FAIL: x_major_o should be high for x-major line");
            
            for (int i = 0; i < 5; i++) begin
                get_next_expected_pixel;
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o !== expected_major) 
                    $fatal(1, "FAIL: major_o mismatch at pixel %0d: got %0d, expected %0d", i, major_o, expected_major);
                if (minor_o !== expected_minor) 
                    $fatal(1, "FAIL: minor_o mismatch at pixel %0d: got %0d, expected %0d", i, minor_o, expected_minor);
            end
        end
    endtask
    
    // Test 5: Line with negative slope
    task test_negative_slope;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Line (0,3) to (4,0)", test_num);
            reset_dut;
            calculate_expected_line(0, 3, 4, 0);
            start_line(0, 3, 4, 0);
            
            for (int i = 0; i < 5; i++) begin
                get_next_expected_pixel;
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o !== expected_major) 
                    $fatal(1, "FAIL: major_o mismatch at pixel %0d: got %0d, expected %0d", i, major_o, expected_major);
                if (minor_o !== expected_minor) 
                    $fatal(1, "FAIL: minor_o mismatch at pixel %0d: got %0d, expected %0d", i, minor_o, expected_minor);
            end
        end
    endtask
    
    // Test 6: Line with negative coordinates
    task test_negative_coords;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Line (-3,-2) to (2,1)", test_num);
            reset_dut;
            calculate_expected_line(-3, -2, 2, 1);
            start_line(-3, -2, 2, 1);
            
            for (int i = 0; i < 6; i++) begin
                get_next_expected_pixel;
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o !== expected_major) 
                    $fatal(1, "FAIL: major_o mismatch at pixel %0d: got %0d, expected %0d", i, major_o, expected_major);
                if (minor_o !== expected_minor) 
                    $fatal(1, "FAIL: minor_o mismatch at pixel %0d: got %0d, expected %0d", i, minor_o, expected_minor);
            end
        end
    endtask
    
    // Test 7: Single point line
    task test_single_point;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Single point (3,3) to (3,3)", test_num);
            reset_dut;
            calculate_expected_line(3, 3, 3, 3);
            start_line(3, 3, 3, 3);
            
            get_next_expected_pixel;
            read_next_pixel;
            if (!valid_o) $fatal(1, "FAIL: valid_o should be high for single point");
            if (major_o !== expected_major) 
                $fatal(1, "FAIL: major_o mismatch: got %0d, expected %0d", major_o, expected_major);
            if (minor_o !== expected_minor) 
                $fatal(1, "FAIL: minor_o mismatch: got %0d, expected %0d", minor_o, expected_minor);
            
            read_next_pixel;
            if (valid_o) $fatal(1, "FAIL: valid_o should be low after single point");
            if (busy_o) $fatal(1, "FAIL: busy_o should be low after single point");
        end
    endtask
    
    // Test 8: Steep line (y-major with negative slope)
    task test_steep_negative;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Steep line (1,4) to (3,0)", test_num);
            reset_dut;
            calculate_expected_line(1, 4, 3, 0);
            start_line(1, 4, 3, 0);
            
            if (x_major_o) $fatal(1, "FAIL: x_major_o should be low for y-major line");
            
            for (int i = 0; i < 5; i++) begin
                get_next_expected_pixel;
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o !== expected_major) 
                    $fatal(1, "FAIL: major_o mismatch at pixel %0d: got %0d, expected %0d", i, major_o, expected_major);
                if (minor_o !== expected_minor) 
                    $fatal(1, "FAIL: minor_o mismatch at pixel %0d: got %0d, expected %0d", i, minor_o, expected_minor);
            end
        end
    endtask
    
    // Test 9: Line with subpixel coordinates
    task test_subpixel;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Line with subpixel coords (0.5,0.5) to (4.5,3.5)", test_num);
            reset_dut;
            // Convert to fixed point (16 fractional bits)
            pixel0_x_i = 0.5 * (1 << subpixel_width);
            pixel0_y_i = 0.5 * (1 << subpixel_width);
            pixel1_x_i = 4.5 * (1 << subpixel_width);
            pixel1_y_i = 3.5 * (1 << subpixel_width);
            
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for busy and raster state
            wait(busy_o === 1);
            #1;
            repeat(3) begin
                @(posedge clk_i);
                #1;
            end
            
            if (!busy_o) $fatal(1, "FAIL: busy_o should be high after draw_line_i");
            
            // Read pixels and verify they're within reasonable range
            for (int i = 0; i < 5; i++) begin
                read_next_pixel;
                if (!valid_o) $fatal(1, "FAIL: valid_o should be high for pixel %0d", i);
                if (major_o < 0 || major_o > 4) 
                    $fatal(1, "FAIL: major_o out of range at pixel %0d: %0d", i, major_o);
                if (minor_o < 0 || minor_o > 3) 
                    $fatal(1, "FAIL: minor_o out of range at pixel %0d: %0d", i, minor_o);
            end
        end
    endtask
    
    // Test 10: Busy signal behavior
    task test_busy_signal;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Busy signal behavior", test_num);
            reset_dut;
            
            // Check busy is low in idle
            if (busy_o) $fatal(1, "FAIL: busy_o should be low in idle state");
            
            // Start line
            start_line(0, 0, 3, 2);
            if (!busy_o) $fatal(1, "FAIL: busy_o should be high during line drawing");
            
            // Read all pixels
            for (int i = 0; i < 4; i++) begin
                read_next_pixel;
            end
            
            // After line complete, busy should be low
            read_next_pixel;
            if (busy_o) $fatal(1, "FAIL: busy_o should be low after line complete");
        end
    endtask
    
    // Test 11: Draw line while busy
    task test_draw_while_busy;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Draw line while busy", test_num);
            reset_dut;
            
            start_line(0, 0, 5, 0);
            
            // Try to start another line while busy
            pixel0_x_i = 10;
            pixel0_y_i = 10;
            pixel1_x_i = 15;
            pixel1_y_i = 10;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Should still be drawing first line
            if (!busy_o) $fatal(1, "FAIL: busy_o should remain high");
            
            // Complete first line
            for (int i = 0; i < 6; i++) begin
                read_next_pixel;
            end
        end
    endtask
    
    // Test 12: Read pixel without drawing
    task test_read_without_draw;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Read pixel without drawing", test_num);
            reset_dut;
            
            read_next_pixel;
            if (valid_o) $fatal(1, "FAIL: valid_o should be low when no line is being drawn");
            if (busy_o) $fatal(1, "FAIL: busy_o should be low when no line is being drawn");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting Bresenham Line Testbench");
        
        test_reset;
        test_horizontal_line;
        test_vertical_line;
        test_diagonal_positive;
        test_negative_slope;
        test_negative_coords;
        test_single_point;
        test_steep_negative;
        test_subpixel;
        test_busy_signal;
        test_draw_while_busy;
        test_read_without_draw;
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Simulation timeout");
    end
    
endmodule
