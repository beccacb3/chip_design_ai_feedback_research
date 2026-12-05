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
    typedef struct {
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        string test_name;
    } test_case_t;
    
    test_case_t test_cases[];
    
    // Helper task to apply reset
    task apply_reset();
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
    task check_idle();
        if (busy_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state");
        if (valid_o !== 0)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state");
    endtask
    
    // Helper task to check line preparation
    task check_line_prep(
        input logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1,
        input string test_name
    );
        logic signed [point_width-1:-subpixel_width] xdiff, ydiff;
        logic signed [point_width-1:-subpixel_width] left_x, left_y, right_x, right_y;
        logic x_major_expected;
        logic minor_slope_positive_expected;
        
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
        check_idle();
    endtask
    
    // Test procedure
    initial begin
        // Initialize test cases
        test_cases = new[7];
        
        // Test 1: draw_started - normal line with positive slope
        test_cases[0].x0 = 16'sd10;
        test_cases[0].y0 = 16'sd10;
        test_cases[0].x1 = 16'sd20;
        test_cases[0].y1 = 16'sd20;
        test_cases[0].test_name = "draw_started";
        
        // Test 2: x_reversed - x1 < x0
        test_cases[1].x0 = 16'sd20;
        test_cases[1].y0 = 16'sd10;
        test_cases[1].x1 = 16'sd10;
        test_cases[1].y1 = 16'sd20;
        test_cases[1].test_name = "x_reversed";
        
        // Test 3: x_normal - x0 < x1
        test_cases[2].x0 = 16'sd10;
        test_cases[2].y0 = 16'sd20;
        test_cases[2].x1 = 16'sd20;
        test_cases[2].y1 = 16'sd10;
        test_cases[2].test_name = "x_normal";
        
        // Test 4: y_reversed - y1 < y0
        test_cases[3].x0 = 16'sd10;
        test_cases[3].y0 = 16'sd20;
        test_cases[3].x1 = 16'sd20;
        test_cases[3].y1 = 16'sd10;
        test_cases[3].test_name = "y_reversed";
        
        // Test 5: y_normal - y0 < y1
        test_cases[4].x0 = 16'sd10;
        test_cases[4].y0 = 16'sd10;
        test_cases[4].x1 = 16'sd20;
        test_cases[4].y1 = 16'sd20;
        test_cases[4].test_name = "y_normal";
        
        // Test 6: horizontal_line
        test_cases[5].x0 = 16'sd5;
        test_cases[5].y0 = 16'sd10;
        test_cases[5].x1 = 16'sd15;
        test_cases[5].y1 = 16'sd10;
        test_cases[5].test_name = "horizontal_line";
        
        // Test 7: vertical_line
        test_cases[6].x0 = 16'sd10;
        test_cases[6].y0 = 16'sd5;
        test_cases[6].x1 = 16'sd10;
        test_cases[6].y1 = 16'sd15;
        test_cases[6].test_name = "vertical_line";
        
        // Apply reset
        apply_reset();
        
        // Check idle behavior in wait_state
        check_idle();
        
        // Test each scenario
        for (int i = 0; i < 7; i++) begin
            // Set inputs
            pixel0_x_i = test_cases[i].x0;
            pixel0_y_i = test_cases[i].y0;
            pixel1_x_i = test_cases[i].x1;
            pixel1_y_i = test_cases[i].y1;
            
            // Assert draw_line_i
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Check line preparation
            check_line_prep(
                test_cases[i].x0, test_cases[i].y0,
                test_cases[i].x1, test_cases[i].y1,
                test_cases[i].test_name
            );
        end
        
        // Test single_point (x0==x1 && y0==y1)
        pixel0_x_i = 16'sd10;
        pixel0_y_i = 16'sd10;
        pixel1_x_i = 16'sd10;
        pixel1_y_i = 16'sd10;
        
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        
        // Check line preparation for single point
        check_line_prep(
            16'sd10, 16'sd10, 16'sd10, 16'sd10, "single_point"
        );
        
        // Final check - ensure we're back in wait state
        check_idle();
        
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WAIT_STATE] Simulation timeout");
    end
    
endmodule
