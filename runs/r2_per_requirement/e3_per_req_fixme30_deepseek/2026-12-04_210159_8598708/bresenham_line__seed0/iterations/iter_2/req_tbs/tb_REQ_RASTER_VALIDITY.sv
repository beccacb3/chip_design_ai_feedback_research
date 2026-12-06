`timescale 1ns/1ps

module tb_REQ_RASTER_VALIDITY;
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
    
    // Task to start a line drawing and wait for raster_state
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        integer wait_count;
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for busy_o to go high (line_prep_state)
            wait_count = 0;
            while (!busy_o && wait_count < 10) begin
                @(posedge clk_i);
                #1;
                wait_count = wait_count + 1;
            end
            
            // Wait for busy_o to go low (raster_state complete)
            // But we need to be in raster_state, so wait for valid_o to be asserted
            // or wait for a few more cycles
            wait_count = 0;
            while (!valid_o && wait_count < 10) begin
                @(posedge clk_i);
                #1;
                wait_count = wait_count + 1;
            end
            
            // If valid_o is not asserted, wait for it
            if (!valid_o) begin
                @(posedge clk_i);
                #1;
            end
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
        integer wait_count;
        begin
            // Set read signal
            read_pixel_i = read_requested;
            
            // Wait for raster state processing
            // Need to wait for the DUT to process the read request
            // The DUT updates valid_o on the next clock edge after processing
            wait_count = 0;
            while (wait_count < 5) begin
                @(posedge clk_i);
                #1;
                wait_count = wait_count + 1;
                // Check if we're in raster_state (busy_o high)
                if (busy_o) begin
                    // We're in raster_state, check valid_o
                    break;
                end
            end
            
            // Calculate expected valid
            if (current_inside && (read_requested || prev_was_outside))
                expected_valid = 1;
            else
                expected_valid = 0;
            
            // Check valid_o
            if (valid_o !== expected_valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o mismatch: expected %0d, got %0d (read=%0d, prev_out=%0d, inside=%0d)",
                       expected_valid, valid_o, read_requested, prev_was_outside, current_inside);
            end
            
            // Check coordinates if valid
            if (valid_o) begin
                if (major_o !== exp_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] major_o mismatch: expected %0d, got %0d",
                           exp_major, major_o);
                end
                if (minor_o !== exp_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] minor_o mismatch: expected %0d, got %0d",
                           exp_minor, minor_o);
                end
            end
            
            // Check x_major_o
            if (x_major_o !== exp_x_major) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] x_major_o mismatch: expected %0d, got %0d",
                       exp_x_major, x_major_o);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Testbench timeout");
    end

endmodule
