module tb_REQ_RASTER_STEP_NEG_SLOPE;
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test state
    integer test_num;
    integer pixel_count;
    integer expected_major;
    integer expected_minor;
    integer expected_eps;
    integer delta_major;
    integer delta_minor;
    integer major_goal;
    integer minor_slope_positive;
    integer x_major;
    integer eps_delta_minor;
    integer current_major;
    integer current_minor;
    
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
            @(posedge clk_i);
            #1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask
    
    // Task to check pixel output
    task check_pixel;
        input integer exp_major;
        input integer exp_minor;
        input integer exp_valid;
        input string scenario;
        begin
            if (valid_o !== exp_valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: valid_o mismatch. Expected %0d, got %0d", scenario, exp_valid, valid_o);
            end
            if (exp_valid) begin
                if (major_o !== exp_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: major_o mismatch. Expected %0d, got %0d", scenario, exp_major, major_o);
                end
                if (minor_o !== exp_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: minor_o mismatch. Expected %0d, got %0d", scenario, exp_minor, minor_o);
                end
            end
        end
    endtask
    
    // Task to wait for first valid pixel after line_state
    task wait_first_valid;
        begin
            // Wait for busy to be asserted
            while (!busy_o) begin
                @(posedge clk_i);
                #1;
            end
            // Wait for valid_o to be asserted (first pixel in line_state)
            while (!valid_o) begin
                @(posedge clk_i);
                #1;
            end
            // Sample the first pixel
            #1;
        end
    endtask
    
    // Task to wait for busy to deassert
    task wait_not_busy;
        begin
            while (busy_o) begin
                @(posedge clk_i);
                #1;
            end
        end
    endtask
    
    // Test 1: neg_slope_y_major - y-major line with negative slope
    task test_neg_slope_y_major;
        begin
            $display("Starting test: neg_slope_y_major");
            reset_dut();
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            // xdiff = 5, ydiff = 10, y-major
            // delta_major = 10, delta_minor = 5
            // major_goal = 0 (decrementing from 10)
            start_line(0, 10, 5, 0);
            
            // Wait for first valid pixel
            wait_first_valid();
            
            // Check x_major_o is 0 (y-major)
            if (x_major_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: x_major_o should be 0 for y-major line");
            end
            
            // First pixel should be (10, 0) - major=10, minor=0
            // The DUT reorders to start from the higher y-coordinate
            check_pixel(10, 0, 1, "neg_slope_y_major first pixel");
            
            // Read pixels and verify
            // Expected sequence for y-major negative slope:
            // (10,0), (9,0), (9,1), (8,1), (8,2), (7,2), (7,3), (6,3), (6,4), (5,4), (5,5)
            read_next_pixel();
            check_pixel(9, 0, 1, "neg_slope_y_major pixel 2");
            
            read_next_pixel();
            check_pixel(9, 1, 1, "neg_slope_y_major pixel 3");
            
            read_next_pixel();
            check_pixel(8, 1, 1, "neg_slope_y_major pixel 4");
            
            read_next_pixel();
            check_pixel(8, 2, 1, "neg_slope_y_major pixel 5");
            
            read_next_pixel();
            check_pixel(7, 2, 1, "neg_slope_y_major pixel 6");
            
            read_next_pixel();
            check_pixel(7, 3, 1, "neg_slope_y_major pixel 7");
            
            read_next_pixel();
            check_pixel(6, 3, 1, "neg_slope_y_major pixel 8");
            
            read_next_pixel();
            check_pixel(6, 4, 1, "neg_slope_y_major pixel 9");
            
            read_next_pixel();
            check_pixel(5, 4, 1, "neg_slope_y_major pixel 10");
            
            read_next_pixel();
            check_pixel(5, 5, 1, "neg_slope_y_major pixel 11");
            
            // Wait for busy to deassert
            wait_not_busy();
            $display("PASS: neg_slope_y_major test completed");
        end
    endtask
    
    // Test 2: neg_slope_x_major - x-major line with negative slope
    task test_neg_slope_x_major;
        begin
            $display("Starting test: neg_slope_x_major");
            reset_dut();
            
            // Line from (0, 10) to (10, 0) - x-major, negative slope
            // xdiff = 10, ydiff = 10, x-major (equal, x-major)
            // delta_major = 10, delta_minor = 10
            // major_goal = 10 (incrementing from 0)
            start_line(0, 10, 10, 0);
            
            // Wait for first valid pixel
            wait_first_valid();
            
            // Check x_major_o is 1 (x-major)
            if (x_major_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: x_major_o should be 1 for x-major line");
            end
            
            // First pixel should be (0, 10)
            check_pixel(0, 10, 1, "neg_slope_x_major first pixel");
            
            // Read pixels and verify
            // Expected sequence for x-major negative slope:
            // (0,10), (1,9), (2,8), (3,7), (4,6), (5,5), (6,4), (7,3), (8,2), (9,1), (10,0)
            read_next_pixel();
            check_pixel(1, 9, 1, "neg_slope_x_major pixel 2");
            
            read_next_pixel();
            check_pixel(2, 8, 1, "neg_slope_x_major pixel 3");
            
            read_next_pixel();
            check_pixel(3, 7, 1, "neg_slope_x_major pixel 4");
            
            read_next_pixel();
            check_pixel(4, 6, 1, "neg_slope_x_major pixel 5");
            
            read_next_pixel();
            check_pixel(5, 5, 1, "neg_slope_x_major pixel 6");
            
            read_next_pixel();
            check_pixel(6, 4, 1, "neg_slope_x_major pixel 7");
            
            read_next_pixel();
            check_pixel(7, 3, 1, "neg_slope_x_major pixel 8");
            
            read_next_pixel();
            check_pixel(8, 2, 1, "neg_slope_x_major pixel 9");
            
            read_next_pixel();
            check_pixel(9, 1, 1, "neg_slope_x_major pixel 10");
            
            read_next_pixel();
            check_pixel(10, 0, 1, "neg_slope_x_major pixel 11");
            
            // Wait for busy to deassert
            wait_not_busy();
            $display("PASS: neg_slope_x_major test completed");
        end
    endtask
    
    // Test 3: neg_slope_inc_minor - negative slope with minor increment
    task test_neg_slope_inc_minor;
        begin
            $display("Starting test: neg_slope_inc_minor");
            reset_dut();
            
            // Line from (0, 5) to (10, 0) - x-major, negative slope
            // xdiff = 10, ydiff = 5, x-major
            // delta_major = 10, delta_minor = 5
            // This will have some steps where minor increments
            start_line(0, 5, 10, 0);
            
            // Wait for first valid pixel
            wait_first_valid();
            
            // Check x_major_o is 1 (x-major)
            if (x_major_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: x_major_o should be 1 for x-major line");
            end
            
            // First pixel should be (0, 5)
            check_pixel(0, 5, 1, "neg_slope_inc_minor first pixel");
            
            // Read pixels and verify
            // Expected sequence for x-major negative slope with delta_minor=5, delta_major=10:
            // (0,5), (1,5), (2,4), (3,4), (4,3), (5,3), (6,2), (7,2), (8,1), (9,1), (10,0)
            read_next_pixel();
            check_pixel(1, 5, 1, "neg_slope_inc_minor pixel 2");
            
            read_next_pixel();
            check_pixel(2, 4, 1, "neg_slope_inc_minor pixel 3");
            
            read_next_pixel();
            check_pixel(3, 4, 1, "neg_slope_inc_minor pixel 4");
            
            read_next_pixel();
            check_pixel(4, 3, 1, "neg_slope_inc_minor pixel 5");
            
            read_next_pixel();
            check_pixel(5, 3, 1, "neg_slope_inc_minor pixel 6");
            
            read_next_pixel();
            check_pixel(6, 2, 1, "neg_slope_inc_minor pixel 7");
            
            read_next_pixel();
            check_pixel(7, 2, 1, "neg_slope_inc_minor pixel 8");
            
            read_next_pixel();
            check_pixel(8, 1, 1, "neg_slope_inc_minor pixel 9");
            
            read_next_pixel();
            check_pixel(9, 1, 1, "neg_slope_inc_minor pixel 10");
            
            read_next_pixel();
            check_pixel(10, 0, 1, "neg_slope_inc_minor pixel 11");
            
            // Wait for busy to deassert
            wait_not_busy();
            $display("PASS: neg_slope_inc_minor test completed");
        end
    endtask
    
    // Test 4: neg_slope_no_inc_minor - negative slope without minor increment
    task test_neg_slope_no_inc_minor;
        begin
            $display("Starting test: neg_slope_no_inc_minor");
            reset_dut();
            
            // Line from (0, 10) to (10, 9) - x-major, negative slope
            // xdiff = 10, ydiff = 1, x-major
            // delta_major = 10, delta_minor = 1
            // Minor will rarely increment
            start_line(0, 10, 10, 9);
            
            // Wait for first valid pixel
            wait_first_valid();
            
            // Check x_major_o is 1 (x-major)
            if (x_major_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: x_major_o should be 1 for x-major line");
            end
            
            // First pixel should be (0, 10)
            check_pixel(0, 10, 1, "neg_slope_no_inc_minor first pixel");
            
            // Read pixels and verify
            // Expected sequence for x-major negative slope with delta_minor=1, delta_major=10:
            // (0,10), (1,10), (2,10), (3,10), (4,10), (5,10), (6,10), (7,10), (8,10), (9,10), (10,9)
            read_next_pixel();
            check_pixel(1, 10, 1, "neg_slope_no_inc_minor pixel 2");
            
            read_next_pixel();
            check_pixel(2, 10, 1, "neg_slope_no_inc_minor pixel 3");
            
            read_next_pixel();
            check_pixel(3, 10, 1, "neg_slope_no_inc_minor pixel 4");
            
            read_next_pixel();
            check_pixel(4, 10, 1, "neg_slope_no_inc_minor pixel 5");
            
            read_next_pixel();
            check_pixel(5, 10, 1, "neg_slope_no_inc_minor pixel 6");
            
            read_next_pixel();
            check_pixel(6, 10, 1, "neg_slope_no_inc_minor pixel 7");
            
            read_next_pixel();
            check_pixel(7, 10, 1, "neg_slope_no_inc_minor pixel 8");
            
            read_next_pixel();
            check_pixel(8, 10, 1, "neg_slope_no_inc_minor pixel 9");
            
            read_next_pixel();
            check_pixel(9, 10, 1, "neg_slope_no_inc_minor pixel 10");
            
            read_next_pixel();
            check_pixel(10, 9, 1, "neg_slope_no_inc_minor pixel 11");
            
            // Wait for busy to deassert
            wait_not_busy();
            $display("PASS: neg_slope_no_inc_minor test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_neg_slope_y_major();
        test_neg_slope_x_major();
        test_neg_slope_inc_minor();
        test_neg_slope_no_inc_minor();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Testbench timeout");
    end
    
endmodule
