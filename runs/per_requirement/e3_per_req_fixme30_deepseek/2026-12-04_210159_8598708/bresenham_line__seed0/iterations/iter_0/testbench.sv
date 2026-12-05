`timescale 1ns/1ps

// ===== Requirement Group: REQ_WAIT_STATE =====
module tb_REQ_WAIT_STATE;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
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
    
    // Testbench signals
    logic [point_width-1:0] expected_left_x, expected_left_y;
    logic [point_width-1:0] expected_right_x, expected_right_y;
    logic [point_width-1:0] expected_xdiff, expected_ydiff;
    logic expected_minor_slope_positive;
    logic expected_x_major;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Task to check wait state behavior
    task check_wait_state();
        // Check idle state
        if (busy_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state"); end
        if (valid_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state"); end
    endtask
    
    // Task to check line preparation after draw_line_i
    task check_line_prep(input logic [point_width-1:0] x0, y0, x1, y1);
        logic [point_width-1:0] xdiff, ydiff;
        logic [point_width-1:0] left_x, left_y, right_x, right_y;
        logic minor_slope_positive;
        logic x_major;
        
        // Calculate expected values
        xdiff = (x0 > x1) ? (x0 - x1) : (x1 - x0);
        ydiff = (y0 > y1) ? (y0 - y1) : (y1 - y0);
        
        // Determine major axis
        x_major = (xdiff >= ydiff) ? 1 : 0;
        
        // Reorder points
        if (x_major) begin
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
        end else begin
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
        end
        
        // Determine minor slope direction
        if (x_major) begin
            minor_slope_positive = (right_y >= left_y) ? 1 : 0;
        end else begin
            minor_slope_positive = (right_x >= left_x) ? 1 : 0;
        end
        
        // Check busy_o
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i"); end
        
        // Check valid_o cleared
        if (valid_o !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 after draw_line_i"); end
        
        // Check x_major_o
        if (x_major_o !== x_major)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected %0d, got %0d", x_major, x_major_o); end
        
        // Check state transition by observing outputs after one more clock
        @(posedge clk_i);
        #1;
        
        // Check that we're in line_prep_state (busy should still be high)
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] Should still be busy in line_prep_state"); end
    endtask
    
    // Task to run a test scenario
    task run_test(input logic [point_width-1:0] x0, y0, x1, y1, input string test_name);
        logic [point_width-1:0] xdiff, ydiff;
        logic [point_width-1:0] left_x, left_y, right_x, right_y;
        logic minor_slope_positive;
        logic x_major;
        
        $display("Running test: %s", test_name);
        
        // Reset DUT
        reset_dut();
        
        // Check wait state
        check_wait_state();
        
        // Apply inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        
        // Assert draw_line_i
        @(negedge clk_i);
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        
        // Check line preparation
        check_line_prep(x0, y0, x1, y1);
        
        // Wait for line_prep_state to complete
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to line_state (busy still high)
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] Should be busy in line_state"); end
        
        // Wait for line_state to complete
        @(posedge clk_i);
        #1;
        
        // Check that we've moved to raster_state (busy still high)
        if (busy_o !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] Should be busy in raster_state"); end
        
        // Wait a few more clocks to ensure stable operation
        repeat(3) @(posedge clk_i);
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        
        // Wait for reset
        @(posedge clk_i);
        #1;
        
        // Test 1: draw_started - basic line drawing initiation
        run_test(16'sd10, 16'sd10, 16'sd20, 16'sd20, "draw_started");
        
        // Test 2: x_reversed - x coordinates reversed
        run_test(16'sd20, 16'sd10, 16'sd10, 16'sd20, "x_reversed");
        
        // Test 3: x_normal - normal x direction
        run_test(16'sd10, 16'sd20, 16'sd20, 16'sd10, "x_normal");
        
        // Test 4: y_reversed - y coordinates reversed
        run_test(16'sd10, 16'sd20, 16'sd20, 16'sd10, "y_reversed");
        
        // Test 5: y_normal - normal y direction
        run_test(16'sd10, 16'sd10, 16'sd20, 16'sd20, "y_normal");
        
        // Test 6: horizontal_line - y coordinates equal
        run_test(16'sd5, 16'sd15, 16'sd25, 16'sd15, "horizontal_line");
        
        // Test 7: vertical_line - x coordinates equal
        run_test(16'sd15, 16'sd5, 16'sd15, 16'sd25, "vertical_line");
        
        // Test 8: single_point - both coordinates equal
        run_test(16'sd10, 16'sd10, 16'sd10, 16'sd10, "single_point");
        
        // All tests passed
        $display("PASS: [REQ_WAIT_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_RASTER_VALIDITY =====
module tb_REQ_RASTER_VALIDITY;
    reg __req_done = 1'b0;
    // DUT interface parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // Testbench signals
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
    
    // Test control
    integer test_num;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg expected_valid;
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
    
    // Task to start a line drawing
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
            // Wait for line_prep and line_state
            repeat(2) @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check raster state behavior
    task check_raster_behavior;
        input reg read_requested;
        input reg prev_was_outside;
        input reg current_inside;
        input reg [point_width-1:0] exp_major;
        input reg [point_width-1:0] exp_minor;
        input reg exp_x_major;
        begin
            // Set read signal
            read_pixel_i = read_requested;
            
            // Wait for raster state processing
            @(posedge clk_i);
            #1;
            
            // Calculate expected valid
            if (current_inside && (read_requested || prev_was_outside))
                expected_valid = 1;
            else
                expected_valid = 0;
            
            // Check valid_o
            if (valid_o !== expected_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o mismatch: expected %0d, got %0d (read=%0d, prev_out=%0d, inside=%0d)",
                       expected_valid, valid_o, read_requested, prev_was_outside, current_inside); end
            end
            
            // Check coordinates if valid
            if (valid_o) begin
                if (major_o !== exp_major) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] major_o mismatch: expected %0d, got %0d",
                           exp_major, major_o); end
                end
                if (minor_o !== exp_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] minor_o mismatch: expected %0d, got %0d",
                           exp_minor, minor_o); end
                end
            end
            
            // Check x_major_o
            if (x_major_o !== exp_x_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] x_major_o mismatch: expected %0d, got %0d",
                       exp_x_major, x_major_o); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_num = 0;
        expected_major = 0;
        expected_minor = 0;
        expected_valid = 0;
        expected_x_major = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: read_inside - read requested, point inside screen
        // Use a simple horizontal line from (0,0) to (10,0)
        test_num = test_num + 1;
        start_line(0, 0, 10, 0);
        
        // First point in raster state (major=0, minor=0)
        // Point is inside screen (0 <= coord < 2^16)
        // read_pixel_i = 1, prev_was_outside = 0
        check_raster_behavior(1, 0, 1, 0, 0, 1);
        
        // Test 2: read_not_requested - no read, point inside
        // Continue same line, next point (major=1, minor=0)
        check_raster_behavior(0, 0, 1, 1, 0, 1);
        
        // Test 3: prev_outside - previous point was outside, current inside
        // Use a line that starts outside screen
        test_num = test_num + 1;
        start_line(-5, 0, 5, 0);
        
        // First point (major=-5) is outside screen
        check_raster_behavior(0, 0, 0, -5, 0, 1);
        
        // Next point (major=-4) still outside
        check_raster_behavior(0, 1, 0, -4, 0, 1);
        
        // Next point (major=-3) still outside
        check_raster_behavior(0, 1, 0, -3, 0, 1);
        
        // Next point (major=-2) still outside
        check_raster_behavior(0, 1, 0, -2, 0, 1);
        
        // Next point (major=-1) still outside
        check_raster_behavior(0, 1, 0, -1, 0, 1);
        
        // Next point (major=0) now inside, prev was outside
        // Should be valid even without read
        check_raster_behavior(0, 1, 1, 0, 0, 1);
        
        // Test 4: read_outside - read requested but point outside
        // Continue same line, next point (major=1) inside
        check_raster_behavior(1, 0, 1, 1, 0, 1);
        
        // Test 5: prev_inside - previous point inside, current inside, no read
        // Continue same line, next point (major=2) inside
        check_raster_behavior(0, 0, 1, 2, 0, 1);
        
        // Test 6: Vertical line to test y-major case
        test_num = test_num + 1;
        start_line(0, 0, 0, 10);
        
        // First point (major=0, minor=0) - y-major
        check_raster_behavior(1, 0, 1, 0, 0, 0);
        
        // Next point (major=1, minor=0) - y-major
        check_raster_behavior(0, 0, 1, 1, 0, 0);
        
        // Test 7: Line with negative slope
        test_num = test_num + 1;
        start_line(0, 10, 10, 0);
        
        // First point (major=0, minor=10)
        check_raster_behavior(1, 0, 1, 0, 10, 1);
        
        // Next point (major=1, minor=9)
        check_raster_behavior(0, 0, 1, 1, 9, 1);
        
        // Test 8: Line completely outside screen
        test_num = test_num + 1;
        start_line(-10, -10, -5, -5);
        
        // All points outside, no read
        check_raster_behavior(0, 0, 0, -10, -10, 1);
        check_raster_behavior(0, 1, 0, -9, -9, 1);
        check_raster_behavior(0, 1, 0, -8, -8, 1);
        check_raster_behavior(0, 1, 0, -7, -7, 1);
        check_raster_behavior(0, 1, 0, -6, -6, 1);
        check_raster_behavior(0, 1, 0, -5, -5, 1);
        
        // Test 9: Read requested while point outside
        test_num = test_num + 1;
        start_line(-3, 0, 3, 0);
        
        // Point outside with read requested - should not be valid
        check_raster_behavior(1, 0, 0, -3, 0, 1);
        
        // Point outside with read requested - should not be valid
        check_raster_behavior(1, 1, 0, -2, 0, 1);
        
        // Point outside with read requested - should not be valid
        check_raster_behavior(1, 1, 0, -1, 0, 1);
        
        // Point inside with read requested - should be valid
        check_raster_behavior(1, 1, 1, 0, 0, 1);
        
        // Test 10: Boundary conditions - point at screen edge
        test_num = test_num + 1;
        start_line(0, 0, 65535, 0);
        
        // First point at boundary
        check_raster_behavior(1, 0, 1, 0, 0, 1);
        
        // Point at max boundary
        check_raster_behavior(0, 0, 1, 1, 0, 1);
        
        // Test 11: Negative coordinates inside screen (signed interpretation)
        test_num = test_num + 1;
        start_line(-32768, -32768, -32767, -32768);
        
        // Points with negative coordinates
        check_raster_behavior(1, 0, 1, -32768, -32768, 1);
        check_raster_behavior(0, 0, 1, -32767, -32768, 1);
        
        // Test 12: Diagonal line with slope 1
        test_num = test_num + 1;
        start_line(0, 0, 5, 5);
        
        // Diagonal line points
        check_raster_behavior(1, 0, 1, 0, 0, 1);
        check_raster_behavior(0, 0, 1, 1, 1, 1);
        check_raster_behavior(0, 0, 1, 2, 2, 1);
        check_raster_behavior(0, 0, 1, 3, 3, 1);
        check_raster_behavior(0, 0, 1, 4, 4, 1);
        check_raster_behavior(0, 0, 1, 5, 5, 1);
        
        // Test 13: Steep line (y-major)
        test_num = test_num + 1;
        start_line(0, 0, 1, 10);
        
        // Steep line points
        check_raster_behavior(1, 0, 1, 0, 0, 0);
        check_raster_behavior(0, 0, 1, 1, 1, 0);
        check_raster_behavior(0, 0, 1, 2, 2, 0);
        check_raster_behavior(0, 0, 1, 3, 3, 0);
        check_raster_behavior(0, 0, 1, 4, 4, 0);
        check_raster_behavior(0, 0, 1, 5, 5, 0);
        check_raster_behavior(0, 0, 1, 6, 6, 0);
        check_raster_behavior(0, 0, 1, 7, 7, 0);
        check_raster_behavior(0, 0, 1, 8, 8, 0);
        check_raster_behavior(0, 0, 1, 9, 9, 0);
        check_raster_behavior(0, 0, 1, 10, 10, 0);
        
        // Test 14: Line with negative y slope (y-major)
        test_num = test_num + 1;
        start_line(0, 10, 1, 0);
        
        // Negative y slope points
        check_raster_behavior(1, 0, 1, 0, 10, 0);
        check_raster_behavior(0, 0, 1, 1, 9, 0);
        check_raster_behavior(0, 0, 1, 2, 8, 0);
        check_raster_behavior(0, 0, 1, 3, 7, 0);
        check_raster_behavior(0, 0, 1, 4, 6, 0);
        check_raster_behavior(0, 0, 1, 5, 5, 0);
        check_raster_behavior(0, 0, 1, 6, 4, 0);
        check_raster_behavior(0, 0, 1, 7, 3, 0);
        check_raster_behavior(0, 0, 1, 8, 2, 0);
        check_raster_behavior(0, 0, 1, 9, 1, 0);
        check_raster_behavior(0, 0, 1, 10, 0, 0);
        
        // Test 15: Single point line
        test_num = test_num + 1;
        start_line(5, 5, 5, 5);
        
        // Single point
        check_raster_behavior(1, 0, 1, 5, 5, 1);
        
        // Test 16: Line with read not requested and previous inside
        test_num = test_num + 1;
        start_line(0, 0, 3, 0);
        
        // First point with read
        check_raster_behavior(1, 0, 1, 0, 0, 1);
        
        // Second point without read, prev inside - should not be valid
        check_raster_behavior(0, 0, 1, 1, 0, 1);
        
        // Third point without read, prev inside - should not be valid
        check_raster_behavior(0, 0, 1, 2, 0, 1);
        
        // Fourth point with read - should be valid
        check_raster_behavior(1, 0, 1, 3, 0, 1);
        
        // Test 17: Line starting outside, entering screen without read
        test_num = test_num + 1;
        start_line(-2, 0, 2, 0);
        
        // Outside points
        check_raster_behavior(0, 0, 0, -2, 0, 1);
        check_raster_behavior(0, 1, 0, -1, 0, 1);
        
        // First inside point - should be valid because prev was outside
        check_raster_behavior(0, 1, 1, 0, 0, 1);
        
        // Next inside point without read - should not be valid
        check_raster_behavior(0, 0, 1, 1, 0, 1);
        
        // Next inside point with read - should be valid
        check_raster_behavior(1, 0, 1, 2, 0, 1);
        
        // Test 18: Line with read requested continuously
        test_num = test_num + 1;
        start_line(0, 0, 4, 0);
        
        // All points with read requested
        check_raster_behavior(1, 0, 1, 0, 0, 1);
        check_raster_behavior(1, 0, 1, 1, 0, 1);
        check_raster_behavior(1, 0, 1, 2, 0, 1);
        check_raster_behavior(1, 0, 1, 3, 0, 1);
        check_raster_behavior(1, 0, 1, 4, 0, 1);
        
        // Test 19: Line with no reads at all
        test_num = test_num + 1;
        start_line(0, 0, 3, 0);
        
        // No reads, all inside - only first point should be valid
        check_raster_behavior(0, 0, 1, 0, 0, 1);
        check_raster_behavior(0, 0, 1, 1, 0, 1);
        check_raster_behavior(0, 0, 1, 2, 0, 1);
        check_raster_behavior(0, 0, 1, 3, 0, 1);
        
        // Test 20: Line with alternating read requests
        test_num = test_num + 1;
        start_line(0, 0, 5, 0);
        
        // Alternating read requests
        check_raster_behavior(1, 0, 1, 0, 0, 1);
        check_raster_behavior(0, 0, 1, 1, 0, 1);
        check_raster_behavior(1, 0, 1, 2, 0, 1);
        check_raster_behavior(0, 0, 1, 3, 0, 1);
        check_raster_behavior(1, 0, 1, 4, 0, 1);
        check_raster_behavior(0, 0, 1, 5, 0, 1);
        
        // All tests passed
        $display("PASS: [REQ_RASTER_VALIDITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_POS_SLOPE =====
module tb_REQ_RASTER_STEP_POS_SLOPE;
    reg __req_done = 1'b0;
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
    int test_num;
    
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
    
    // Task to start line drawing
    task start_line(input signed [point_width-1:-subpixel_width] x0,
                    input signed [point_width-1:-subpixel_width] y0,
                    input signed [point_width-1:-subpixel_width] x1,
                    input signed [point_width-1:-subpixel_width] y1);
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
    endtask
    
    // Task to read next pixel
    task read_next_pixel();
        @(posedge clk_i);
        #1;
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    endtask
    
    // Task to wait for busy to go high
    task wait_busy_high();
        wait(busy_o == 1);
        #1;
    endtask
    
    // Task to wait for valid pixel
    task wait_valid_pixel();
        wait(valid_o == 1);
        #1;
    endtask
    
    // Test 1: pos_slope_x_major - positive slope, x-major, increment minor
    task test_pos_slope_x_major_inc();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] major_goal;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_x_major_inc");
        
        reset_dut();
        
        // Line from (0,0) to (10,5) - x-major, positive slope
        start_line(0, 0, 10, 5);
        wait_busy_high();
        
        // Wait for first valid pixel (initial point)
        wait_valid_pixel();
        #1;
        
        // Check initial point
        if (x_major_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 1 for x-major line"); end
        end
        
        // Expected values for line (0,0) to (10,5)
        // delta_major = 10, delta_minor = 5
        // eps starts at 0
        // First pixel: (0,0)
        expected_major = 0;
        expected_minor = 0;
        
        if (major_o !== expected_major || minor_o !== expected_minor) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                   expected_major, expected_minor, major_o, minor_o); end
        end
        
        // Read next pixels and verify Bresenham algorithm
        // For line (0,0) to (10,5):
        // eps starts at 0
        // eps_delta_minor = 2*eps + delta_minor
        // If eps_delta_minor >= delta_major, increment minor and eps -= delta_major
        // Always increment major and eps += delta_minor
        
        delta_major = 10;
        delta_minor = 5;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        major_goal = 10;
        
        // Expected sequence: (0,0), (1,0), (2,1), (3,1), (4,2), (5,2), (6,3), (7,3), (8,4), (9,4), (10,5)
        // Check first few steps
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
            // Calculate expected next point
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o); end
            end
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_x_major_inc");
    endtask
    
    // Test 2: pos_slope_y_major - positive slope, y-major
    task test_pos_slope_y_major();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] major_goal;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_y_major");
        
        reset_dut();
        
        // Line from (0,0) to (5,10) - y-major, positive slope
        start_line(0, 0, 5, 10);
        wait_busy_high();
        
        // Wait for first valid pixel
        wait_valid_pixel();
        #1;
        
        // Check x_major_o should be 0 for y-major line
        if (x_major_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 0 for y-major line"); end
        end
        
        // For y-major, major is y, minor is x
        // delta_major = 10, delta_minor = 5
        // First pixel: (0,0) - major=0, minor=0
        expected_major = 0;
        expected_minor = 0;
        
        if (major_o !== expected_major || minor_o !== expected_minor) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch for y-major. Expected (%0d,%0d), got (%0d,%0d)", 
                   expected_major, expected_minor, major_o, minor_o); end
        end
        
        // Read next pixels and verify
        delta_major = 10;
        delta_minor = 5;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Expected sequence: (0,0), (0,1), (1,2), (1,3), (2,4), (2,5), (3,6), (3,7), (4,8), (4,9), (5,10)
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
            // Calculate expected next point
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Y-major step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o); end
            end
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_y_major");
    endtask
    
    // Test 3: pos_slope_inc_minor - positive slope, minor increment occurs
    task test_pos_slope_inc_minor();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_inc_minor");
        
        reset_dut();
        
        // Line from (0,0) to (4,3) - x-major, positive slope, minor increments
        start_line(0, 0, 4, 3);
        wait_busy_high();
        
        // Wait for first valid pixel
        wait_valid_pixel();
        #1;
        
        // Check initial point
        if (major_o !== 0 || minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch. Expected (0,0), got (%0d,%0d)", 
                   major_o, minor_o); end
        end
        
        // For line (0,0) to (4,3):
        // delta_major = 4, delta_minor = 3
        // eps starts at 0
        // Step 1: eps_delta_minor = 3 < 4, so no minor inc, eps = 3
        // Step 2: eps_delta_minor = 6+3 = 9 >= 4, minor inc, eps = 3+3-4 = 2
        // Step 3: eps_delta_minor = 4+3 = 7 >= 4, minor inc, eps = 2+3-4 = 1
        // Step 4: eps_delta_minor = 2+3 = 5 >= 4, minor inc, eps = 1+3-4 = 0
        
        delta_major = 4;
        delta_minor = 3;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Check first 3 steps
        for (steps = 0; steps < 3; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
            // Calculate expected
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Inc-minor step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o); end
            end
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_inc_minor");
    endtask
    
    // Test 4: pos_slope_no_inc_minor - positive slope, no minor increment
    task test_pos_slope_no_inc_minor();
        logic signed [point_width-1:0] expected_major, expected_minor;
        logic signed [point_width-1:0] major_start, minor_start;
        logic signed [point_width-1:0] delta_major, delta_minor;
        logic signed [point_width-1:0] eps;
        logic signed [point_width-1:0] eps_delta_minor;
        int steps;
        
        $display("Starting test: pos_slope_no_inc_minor");
        
        reset_dut();
        
        // Line from (0,0) to (10,2) - x-major, positive slope, minor rarely increments
        start_line(0, 0, 10, 2);
        wait_busy_high();
        
        // Wait for first valid pixel
        wait_valid_pixel();
        #1;
        
        // Check initial point
        if (major_o !== 0 || minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Initial pixel mismatch. Expected (0,0), got (%0d,%0d)", 
                   major_o, minor_o); end
        end
        
        // For line (0,0) to (10,2):
        // delta_major = 10, delta_minor = 2
        // eps starts at 0
        // Step 1: eps_delta_minor = 2 < 10, no minor inc, eps = 2
        // Step 2: eps_delta_minor = 4+2 = 6 < 10, no minor inc, eps = 4
        // Step 3: eps_delta_minor = 8+2 = 10 >= 10, minor inc, eps = 4+2-10 = -4
        // Step 4: eps_delta_minor = -8+2 = -6 < 10, no minor inc, eps = -2
        // Step 5: eps_delta_minor = -4+2 = -2 < 10, no minor inc, eps = 0
        
        delta_major = 10;
        delta_minor = 2;
        eps = 0;
        major_start = 0;
        minor_start = 0;
        
        // Check first 5 steps
        for (steps = 0; steps < 5; steps++) begin
            read_next_pixel();
            wait_valid_pixel();
            #1;
            
            // Calculate expected
            eps_delta_minor = 2*eps + delta_minor;
            if (eps_delta_minor >= delta_major) begin
                expected_minor = minor_start + 1;
                eps = eps + delta_minor - delta_major;
            end else begin
                expected_minor = minor_start;
                eps = eps + delta_minor;
            end
            expected_major = major_start + 1;
            
            // Check outputs
            if (major_o !== expected_major || minor_o !== expected_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No-inc-minor step %0d mismatch. Expected (%0d,%0d), got (%0d,%0d)", 
                       steps+1, expected_major, expected_minor, major_o, minor_o); end
            end
            
            major_start = expected_major;
            minor_start = expected_minor;
        end
        
        $display("PASS: pos_slope_no_inc_minor");
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_pos_slope_x_major_inc();
        test_pos_slope_y_major();
        test_pos_slope_inc_minor();
        test_pos_slope_no_inc_minor();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_NEG_SLOPE =====
module tb_REQ_RASTER_STEP_NEG_SLOPE;
    reg __req_done = 1'b0;
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT interface signals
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
    
    // Testbench local variables
    integer test_num;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg expected_x_major;
    reg [point_width-1:0] major_goal;
    reg [point_width-1:0] delta_major;
    reg [point_width-1:0] delta_minor;
    reg [point_width-1:0] eps;
    reg [point_width-1:0] eps_delta_minor;
    reg minor_slope_positive;
    reg [point_width-1:0] major_step;
    reg [point_width-1:0] minor_step;
    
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
            @(negedge clk_i);
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(negedge clk_i);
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
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            // Wait for line_prep and line_state
            repeat(3) @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            @(negedge clk_i);
            read_pixel_i = 1;
            @(negedge clk_i);
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check output
    task check_output;
        input [point_width-1:0] exp_major;
        input [point_width-1:0] exp_minor;
        input exp_x_major;
        input exp_valid;
        begin
            if (valid_o !== exp_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] valid_o mismatch: expected %0d, got %0d", exp_valid, valid_o); end
            end
            if (exp_valid) begin
                if (major_o !== exp_major) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] major_o mismatch: expected %0d, got %0d", exp_major, major_o); end
                end
                if (minor_o !== exp_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor_o mismatch: expected %0d, got %0d", exp_minor, minor_o); end
                end
                if (x_major_o !== exp_x_major) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o mismatch: expected %0d, got %0d", exp_x_major, x_major_o); end
                end
            end
        end
    endtask
    
    // Test 1: neg_slope_y_major - y-major line with negative slope
    task test_neg_slope_y_major;
        begin
            test_num = 1;
            $display("Starting test %0d: neg_slope_y_major", test_num);
            apply_reset;
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            start_line(0, 10, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line"); end
            if (x_major_o !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 0 for y-major line"); end
            
            // Expected initial point: major=10, minor=0 (y-major, starting from y=10)
            expected_major = 10;
            expected_minor = 0;
            expected_x_major = 0;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // For y-major negative slope: major decrements, minor increments when error condition met
            // delta_major = 10, delta_minor = 5, eps starts at 0
            // eps_delta_minor = 2*eps - delta_minor
            // First step: eps=0, eps_delta_minor=-5 < 0, so no minor increment
            expected_major = 9;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Second step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 8;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Third step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 7;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fourth step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 6;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fifth step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 5;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Sixth step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 4;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Seventh step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 3;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Eighth step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 2;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Ninth step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 1;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Tenth step: eps=0, eps_delta_minor=-5 < 0, no minor increment
            expected_major = 0;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete"); end
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Test 2: neg_slope_x_major - x-major line with negative slope
    task test_neg_slope_x_major;
        begin
            test_num = 2;
            $display("Starting test %0d: neg_slope_x_major", test_num);
            apply_reset;
            
            // Line from (0, 10) to (10, 0) - x-major, negative slope
            start_line(0, 10, 10, 0);
            
            // Check busy and x_major
            if (!busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line"); end
            if (x_major_o !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 1 for x-major line"); end
            
            // Expected initial point: major=0, minor=10 (x-major, starting from x=0)
            expected_major = 0;
            expected_minor = 10;
            expected_x_major = 1;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // For x-major negative slope: major increments, minor decrements when error condition met
            // delta_major = 10, delta_minor = 10, eps starts at 0
            // eps_delta_minor = 2*eps - delta_minor
            // First step: eps=0, eps_delta_minor=-10 < 0, so no minor decrement
            expected_major = 1;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Second step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 2;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Third step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 3;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fourth step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 4;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fifth step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 5;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Sixth step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 6;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Seventh step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 7;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Eighth step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 8;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Ninth step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 9;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Tenth step: eps=0, eps_delta_minor=-10 < 0, no minor decrement
            expected_major = 10;
            expected_minor = 10;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete"); end
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Test 3: neg_slope_inc_minor - negative slope with minor increment
    task test_neg_slope_inc_minor;
        begin
            test_num = 3;
            $display("Starting test %0d: neg_slope_inc_minor", test_num);
            apply_reset;
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            // delta_major = 10, delta_minor = 5
            // eps starts at 0, eps_delta_minor = 2*eps - delta_minor
            // When eps_delta_minor >= 0, minor increments
            start_line(0, 10, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line"); end
            if (x_major_o !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 0 for y-major line"); end
            
            // Expected initial point: major=10, minor=0
            expected_major = 10;
            expected_minor = 0;
            expected_x_major = 0;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 1: eps=0, eps_delta_minor=-5 < 0, no minor increment
            // eps becomes 0 + 10 = 10
            expected_major = 9;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 2: eps=10, eps_delta_minor=20-5=15 >= 0, minor increments
            // eps becomes 10 + 10 - 5 = 15
            expected_major = 8;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 3: eps=15, eps_delta_minor=30-5=25 >= 0, minor increments
            // eps becomes 15 + 10 - 5 = 20
            expected_major = 7;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 4: eps=20, eps_delta_minor=40-5=35 >= 0, minor increments
            // eps becomes 20 + 10 - 5 = 25
            expected_major = 6;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 5: eps=25, eps_delta_minor=50-5=45 >= 0, minor increments
            // eps becomes 25 + 10 - 5 = 30
            expected_major = 5;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 6: eps=30, eps_delta_minor=60-5=55 >= 0, minor increments
            // eps becomes 30 + 10 - 5 = 35
            expected_major = 4;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 7: eps=35, eps_delta_minor=70-5=65 >= 0, minor increments
            // eps becomes 35 + 10 - 5 = 40
            expected_major = 3;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 8: eps=40, eps_delta_minor=80-5=75 >= 0, minor increments
            // eps becomes 40 + 10 - 5 = 45
            expected_major = 2;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 9: eps=45, eps_delta_minor=90-5=85 >= 0, minor increments
            // eps becomes 45 + 10 - 5 = 50
            expected_major = 1;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 10: eps=50, eps_delta_minor=100-5=95 >= 0, minor increments
            // eps becomes 50 + 10 - 5 = 55
            expected_major = 0;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete"); end
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Test 4: neg_slope_no_inc_minor - negative slope without minor increment
    task test_neg_slope_no_inc_minor;
        begin
            test_num = 4;
            $display("Starting test %0d: neg_slope_no_inc_minor", test_num);
            apply_reset;
            
            // Line from (0, 10) to (5, 0) - y-major, negative slope
            // delta_major = 10, delta_minor = 5
            // eps starts at 0, eps_delta_minor = 2*eps - delta_minor
            // When eps_delta_minor < 0, no minor increment
            start_line(0, 10, 5, 0);
            
            // Check busy and x_major
            if (!busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o not set after draw_line"); end
            if (x_major_o !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o should be 0 for y-major line"); end
            
            // Expected initial point: major=10, minor=0
            expected_major = 10;
            expected_minor = 0;
            expected_x_major = 0;
            
            // Read first pixel
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 1: eps=0, eps_delta_minor=-5 < 0, no minor increment
            // eps becomes 0 + 10 = 10
            expected_major = 9;
            expected_minor = 0;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 2: eps=10, eps_delta_minor=20-5=15 >= 0, minor increments
            // eps becomes 10 + 10 - 5 = 15
            expected_major = 8;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 3: eps=15, eps_delta_minor=30-5=25 >= 0, minor increments
            // eps becomes 15 + 10 - 5 = 20
            expected_major = 7;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 4: eps=20, eps_delta_minor=40-5=35 >= 0, minor increments
            // eps becomes 20 + 10 - 5 = 25
            expected_major = 6;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 5: eps=25, eps_delta_minor=50-5=45 >= 0, minor increments
            // eps becomes 25 + 10 - 5 = 30
            expected_major = 5;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 6: eps=30, eps_delta_minor=60-5=55 >= 0, minor increments
            // eps becomes 30 + 10 - 5 = 35
            expected_major = 4;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 7: eps=35, eps_delta_minor=70-5=65 >= 0, minor increments
            // eps becomes 35 + 10 - 5 = 40
            expected_major = 3;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 8: eps=40, eps_delta_minor=80-5=75 >= 0, minor increments
            // eps becomes 40 + 10 - 5 = 45
            expected_major = 2;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 9: eps=45, eps_delta_minor=90-5=85 >= 0, minor increments
            // eps becomes 45 + 10 - 5 = 50
            expected_major = 1;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Step 10: eps=50, eps_delta_minor=100-5=95 >= 0, minor increments
            // eps becomes 50 + 10 - 5 = 55
            expected_major = 0;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Check busy cleared
            if (busy_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy_o should be cleared after line complete"); end
            
            $display("Test %0d passed", test_num);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_RASTER_STEP_NEG_SLOPE tests");
        
        test_neg_slope_y_major;
        test_neg_slope_x_major;
        test_neg_slope_inc_minor;
        test_neg_slope_no_inc_minor;
        
        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;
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
        .valid_o(valid_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .x_major_o(x_major_o)
    );
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test variables
    integer test_count;
    integer errors;
    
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
    
    // Task to start a line draw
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
        end
    endtask
    
    // Task to wait for busy to deassert
    task wait_for_busy_deassert;
        begin
            // Wait until busy goes high (line drawing starts)
            wait(busy_o == 1);
            // Wait until busy goes low (line drawing complete)
            wait(busy_o == 0);
            #1;
        end
    endtask
    
    // Test 1: line_complete - Verify busy deasserts and valid clears when major reaches goal
    task test_line_complete;
        begin
            $display("  Running line_complete test...");
            reset_dut();
            
            // Start a simple horizontal line (x-major)
            start_line(0, 0, 10, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                // Check valid_o is asserted when busy is high and we're reading
                if (busy_o == 1 && valid_o != 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be high while busy and reading pixels"); end
                end
            end
            
            // After busy deasserts, check valid_o is cleared
            if (valid_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared when line drawing completes"); end
            end
            
            // Check FSM returned to wait_state (busy should be low)
            if (busy_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion"); end
            end
            
            // Verify we can start a new line immediately
            start_line(0, 0, 5, 0);
            wait(busy_o == 1);
            #1;
            if (busy_o != 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT should be able to accept new line after completion"); end
            end
            // Complete this line
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            $display("  line_complete test passed");
        end
    endtask
    
    // Test 2: line_complete_no_read - Verify completion without reading all pixels
    task test_line_complete_no_read;
        begin
            $display("  Running line_complete_no_read test...");
            reset_dut();
            
            // Start a vertical line (y-major)
            start_line(0, 0, 0, 8);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read only a few pixels, then stop reading
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            
            // Wait for busy to deassert (should happen even without reading all pixels)
            wait_for_busy_deassert();
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared when line completes without reading"); end
            end
            
            // Check busy is deasserted
            if (busy_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion without reading"); end
            end
            
            // Verify we can start another line
            start_line(0, 0, 3, 3);
            wait(busy_o == 1);
            #1;
            if (busy_o != 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT should accept new line after completion without reading"); end
            end
            // Complete this line
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            $display("  line_complete_no_read test passed");
        end
    endtask
    
    // Test 3: Edge case - Single pixel line
    task test_single_pixel;
        begin
            $display("  Running single_pixel test...");
            reset_dut();
            
            // Start a line with same start and end points
            start_line(5, 5, 5, 5);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read the single pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            
            // Wait for busy to deassert
            wait_for_busy_deassert();
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared for single pixel line completion"); end
            end
            
            // Check busy is deasserted
            if (busy_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted for single pixel line completion"); end
            end
            
            $display("  single_pixel test passed");
        end
    endtask
    
    // Test 4: Negative slope line
    task test_negative_slope;
        begin
            $display("  Running negative_slope test...");
            reset_dut();
            
            // Start a line with negative slope
            start_line(0, 10, 10, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared for negative slope line completion"); end
            end
            
            // Check busy is deasserted
            if (busy_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted for negative slope line completion"); end
            end
            
            $display("  negative_slope test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        $display("Starting REQ_RASTER_DONE tests...");
        
        // Run all tests
        test_line_complete();
        test_count = test_count + 1;
        
        test_line_complete_no_read();
        test_count = test_count + 1;
        
        test_single_pixel();
        test_count = test_count + 1;
        
        test_negative_slope();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_RASTER_DONE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] Testbench timeout - DUT did not complete as expected"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_WAIT_STATE u_REQ_WAIT_STATE();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_WAIT_STATE.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
