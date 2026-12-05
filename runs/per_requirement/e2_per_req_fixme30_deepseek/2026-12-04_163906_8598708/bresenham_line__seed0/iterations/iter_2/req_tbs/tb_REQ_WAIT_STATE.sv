module tb_REQ_WAIT_STATE;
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
    
    // Test variables
    logic signed [point_width-1:-subpixel_width] test_x0 [0:7];
    logic signed [point_width-1:-subpixel_width] test_y0 [0:7];
    logic signed [point_width-1:-subpixel_width] test_x1 [0:7];
    logic signed [point_width-1:-subpixel_width] test_y1 [0:7];
    string test_names [0:7];
    
    // Helper task to apply reset
    task apply_reset;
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
    
    // Helper task to check wait state idle behavior
    task check_idle;
        if (busy_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state");
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state");
    endtask
    
    // Helper task to check line preparation
    task check_line_prep;
        input logic signed [point_width-1:-subpixel_width] x0;
        input logic signed [point_width-1:-subpixel_width] y0;
        input logic signed [point_width-1:-subpixel_width] x1;
        input logic signed [point_width-1:-subpixel_width] y1;
        input integer test_idx;
        
        logic signed [point_width-1:-subpixel_width] xdiff, ydiff;
        logic signed [point_width-1:-subpixel_width] left_x, left_y, right_x, right_y;
        logic x_major_expected;
        logic minor_slope_positive_expected;
        string test_name;
        
        test_name = test_names[test_idx];
        
        // Calculate expected values
        xdiff = (x0 > x1) ? (x0 - x1) : (x1 - x0);
        ydiff = (y0 > y1) ? (y0 - y1) : (y1 - y0);
        
        // Determine major axis
        if (xdiff >= ydiff) begin
            x_major_expected = 1;
            // Reorder by x
            if (x0 <= x1) begin
                left_x = x0;
                left_y = y0;
                right_x = x1;
                right_y = y1;
            end else begin
                left_x = x1;
                left_y = y1;
                right_x = x0;
                right_y = y0;
            end
            minor_slope_positive_expected = (right_y >= left_y);
        end else begin
            x_major_expected = 0;
            // Reorder by y
            if (y0 <= y1) begin
                left_x = x0;
                left_y = y0;
                right_x = x1;
                right_y = y1;
            end else begin
                left_x = x1;
                left_y = y1;
                right_x = x0;
                right_y = y0;
            end
            minor_slope_positive_expected = (right_x >= left_x);
        end
        
        // Check busy_o
        if (busy_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 1 after draw_line_i", test_name);
        
        // Check valid_o cleared
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after draw_line_i", test_name);
        
        // Check x_major_o
        if (x_major_o !== x_major_expected)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o mismatch. Expected %0d, got %0d", 
                   test_name, x_major_expected, x_major_o);
        
        // Check that we're in line_prep_state by checking internal behavior
        // The DUT should have captured the coordinates and computed differences
        // We can verify this by checking that after one more clock, we transition to line_state
        @(posedge clk_i);
        #1;
        
        // In line_state, check that major_o and minor_o are set correctly
        if (x_major_expected) begin
            if (major_o !== left_x[point_width-1:0])
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: major_o should be left_x in line_state", test_name);
            if (minor_o !== left_y[point_width-1:0])
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: minor_o should be left_y in line_state", test_name);
        end else begin
            if (major_o !== left_y[point_width-1:0])
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: major_o should be left_y in line_state", test_name);
            if (minor_o !== left_x[point_width-1:0])
                $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: minor_o should be left_x in line_state", test_name);
        end
        
        // Check valid_o is set in line_state
        if (valid_o !== 1)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 1 in line_state", test_name);
        
        // Return to wait state by completing the line
        // Need to read all pixels until busy_o goes low
        while (busy_o === 1) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
        
        // Check we're back in wait state
        check_idle;
    endtask
    
    // Test procedure
    initial begin
        // Initialize test cases
        // Test 0: draw_started - normal line with positive slope
        test_x0[0] = 16'sd10;
        test_y0[0] = 16'sd10;
        test_x1[0] = 16'sd20;
        test_y1[0] = 16'sd20;
        test_names[0] = "draw_started";
        
        // Test 1: x_reversed - x1 < x0
        test_x0[1] = 16'sd20;
        test_y0[1] = 16'sd10;
        test_x1[1] = 16'sd10;
        test_y1[1] = 16'sd20;
        test_names[1] = "x_reversed";
        
        // Test 2: x_normal - x0 < x1
        test_x0[2] = 16'sd10;
        test_y0[2] = 16'sd20;
        test_x1[2] = 16'sd20;
        test_y1[2] = 16'sd10;
        test_names[2] = "x_normal";
        
        // Test 3: y_reversed - y1 < y0
        test_x0[3] = 16'sd10;
        test_y0[3] = 16'sd20;
        test_x1[3] = 16'sd20;
        test_y1[3] = 16'sd10;
        test_names[3] = "y_reversed";
        
        // Test 4: y_normal - y0 < y1
        test_x0[4] = 16'sd10;
        test_y0[4] = 16'sd10;
        test_x1[4] = 16'sd20;
        test_y1[4] = 16'sd20;
        test_names[4] = "y_normal";
        
        // Test 5: horizontal_line
        test_x0[5] = 16'sd5;
        test_y0[5] = 16'sd10;
        test_x1[5] = 16'sd15;
        test_y1[5] = 16'sd10;
        test_names[5] = "horizontal_line";
        
        // Test 6: vertical_line
        test_x0[6] = 16'sd10;
        test_y0[6] = 16'sd5;
        test_x1[6] = 16'sd10;
        test_y1[6] = 16'sd15;
        test_names[6] = "vertical_line";
        
        // Test 7: single_point
        test_x0[7] = 16'sd10;
        test_y0[7] = 16'sd10;
        test_x1[7] = 16'sd10;
        test_y1[7] = 16'sd10;
        test_names[7] = "single_point";
        
        // Apply reset
        apply_reset;
        
        // Check idle behavior in wait_state
        check_idle;
        
        // Test each scenario
        for (int i = 0; i < 8; i++) begin
            // Set inputs
            pixel0_x_i = test_x0[i];
            pixel0_y_i = test_y0[i];
            pixel1_x_i = test_x1[i];
            pixel1_y_i = test_y1[i];
            
            // Assert draw_line_i
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Check line preparation
            check_line_prep(
                test_x0[i], test_y0[i],
                test_x1[i], test_y1[i],
                i
            );
        end
        
        // Final check - ensure we're back in wait state
        check_idle;
        
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WAIT_STATE] Simulation timeout");
    end
    
endmodule
