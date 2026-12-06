`timescale 1ns/1ps

module tb_REQ_RASTER_STEP_POS_SLOPE;
    // DUT interface parameters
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
    
    // Testbench control
    integer test_num = 0;
    integer errors = 0;
    
    // DUT instantiation
    bresenham_line dut(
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
            @(negedge clk_i);
            @(posedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
        end
    endtask
    
    // Task to wait for a specific state
    task wait_for_state;
        input integer target_state;
        integer timeout_count;
        begin
            timeout_count = 0;
            // Wait until busy_o indicates state or timeout
            while (timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                // Check if we're in the target state by observing behavior
                if (target_state == 3) begin // raster_state
                    // In raster_state, busy_o should be high and valid_o may pulse
                    if (busy_o && !valid_o) begin
                        // Check if we're actually in raster by looking at internal behavior
                        // We'll just wait for valid_o to pulse which indicates raster
                        if (valid_o) return;
                    end
                end
                timeout_count = timeout_count + 1;
            end
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Timeout waiting for state %0d", target_state);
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
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            // Wait for busy to go high
            @(posedge clk_i);
            #1;
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] busy_o not set after draw_line_i");
            end
        end
    endtask
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            @(negedge clk_i);
            read_pixel_i = 1;
            @(negedge clk_i);
            read_pixel_i = 0;
            // Wait for valid_o
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] valid_o not set after read_pixel_i");
            end
        end
    endtask
    
    // Test 1: pos_slope_x_major - positive slope, x-major, increment minor
    task test_pos_slope_x_major_inc;
        integer i;
        integer expected_major, expected_minor;
        integer x0, y0, x1, y1;
        integer xdiff, ydiff;
        integer delta_major, delta_minor;
        integer eps;
        integer major_goal;
        integer minor_slope_positive;
        begin
            test_num = test_num + 1;
            $display("Test %0d: pos_slope_x_major_inc", test_num);
            
            reset_dut();
            
            // Line from (0,0) to (5,3) - positive slope, x-major
            x0 = 0; y0 = 0;
            x1 = 5; y1 = 3;
            
            start_line(x0, y0, x1, y1);
            
            // Wait for first valid pixel (line_state)
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No initial valid pixel");
            end
            
            // Check x_major_o
            if (!x_major_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not set for x-major line");
            end
            
            // Check first pixel
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Calculate expected values
            xdiff = 5; ydiff = 3;
            delta_major = 5;
            delta_minor = 3;
            eps = 2 * delta_minor - delta_major; // Initial eps = 2*3 - 5 = 1
            major_goal = 5;
            minor_slope_positive = 1;
            expected_major = 0;
            expected_minor = 0;
            
            // Read pixels until major reaches goal
            for (i = 0; i < 5; i++) begin
                read_next_pixel();
                
                // Check major increment
                expected_major = expected_major + 1;
                if (major_o !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major_o mismatch at step %0d: got %0d, expected %0d", i+1, major_o, expected_major);
                end
                
                // Check minor based on eps
                if (eps >= delta_major) begin
                    expected_minor = expected_minor + 1;
                    eps = eps + 2 * delta_minor - 2 * delta_major;
                end else begin
                    eps = eps + 2 * delta_minor;
                end
                
                if (minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor_o mismatch at step %0d: got %0d, expected %0d", i+1, minor_o, expected_minor);
                end
            end
            
            // Check final pixel
            if (major_o !== 5 || minor_o !== 3) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o);
            end
        end
    endtask
    
    // Test 2: pos_slope_y_major - positive slope, y-major
    task test_pos_slope_y_major;
        integer i;
        integer expected_major, expected_minor;
        integer x0, y0, x1, y1;
        integer xdiff, ydiff;
        integer delta_major, delta_minor;
        integer eps;
        integer major_goal;
        integer minor_slope_positive;
        begin
            test_num = test_num + 1;
            $display("Test %0d: pos_slope_y_major", test_num);
            
            reset_dut();
            
            // Line from (0,0) to (3,5) - positive slope, y-major
            x0 = 0; y0 = 0;
            x1 = 3; y1 = 5;
            
            start_line(x0, y0, x1, y1);
            
            // Wait for first valid pixel
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No initial valid pixel for y-major");
            end
            
            // Check x_major_o
            if (x_major_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o should be 0 for y-major line");
            end
            
            // Check first pixel
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch for y-major: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Calculate expected values
            xdiff = 3; ydiff = 5;
            delta_major = 5;  // y is major
            delta_minor = 3;  // x is minor
            eps = 2 * delta_minor - delta_major; // 2*3 - 5 = 1
            major_goal = 5;
            minor_slope_positive = 1;
            expected_major = 0;
            expected_minor = 0;
            
            // Read pixels until major reaches goal
            for (i = 0; i < 5; i++) begin
                read_next_pixel();
                
                // Check major increment
                expected_major = expected_major + 1;
                if (major_o !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] y-major major_o mismatch at step %0d: got %0d, expected %0d", i+1, major_o, expected_major);
                end
                
                // Check minor based on eps
                if (eps >= delta_major) begin
                    expected_minor = expected_minor + 1;
                    eps = eps + 2 * delta_minor - 2 * delta_major;
                end else begin
                    eps = eps + 2 * delta_minor;
                end
                
                if (minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] y-major minor_o mismatch at step %0d: got %0d, expected %0d", i+1, minor_o, expected_minor);
                end
            end
            
            // Check final pixel
            if (major_o !== 5 || minor_o !== 3) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] y-major final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o);
            end
        end
    endtask
    
    // Test 3: pos_slope_inc_minor - specifically test minor increment
    task test_pos_slope_inc_minor;
        integer i;
        integer expected_major, expected_minor;
        integer x0, y0, x1, y1;
        integer delta_major, delta_minor;
        integer eps;
        integer major_goal;
        begin
            test_num = test_num + 1;
            $display("Test %0d: pos_slope_inc_minor", test_num);
            
            reset_dut();
            
            // Line from (0,0) to (4,3) - slope 0.75, x-major
            // This will have eps values that trigger minor increments
            x0 = 0; y0 = 0;
            x1 = 4; y1 = 3;
            
            start_line(x0, y0, x1, y1);
            
            // Wait for first valid pixel
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No initial valid pixel for inc_minor test");
            end
            
            // Check first pixel
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch for inc_minor: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Calculate expected values
            delta_major = 4;
            delta_minor = 3;
            eps = 2 * delta_minor - delta_major; // 2*3 - 4 = 2
            major_goal = 4;
            expected_major = 0;
            expected_minor = 0;
            
            // Read pixels
            for (i = 0; i < 4; i++) begin
                read_next_pixel();
                
                expected_major = expected_major + 1;
                if (major_o !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] inc_minor major_o mismatch at step %0d: got %0d, expected %0d", i+1, major_o, expected_major);
                end
                
                // Check if minor should increment
                if (eps >= delta_major) begin
                    expected_minor = expected_minor + 1;
                    eps = eps + 2 * delta_minor - 2 * delta_major;
                end else begin
                    eps = eps + 2 * delta_minor;
                end
                
                if (minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] inc_minor minor_o mismatch at step %0d: got %0d, expected %0d", i+1, minor_o, expected_minor);
                end
            end
            
            // Verify we had at least one minor increment
            if (expected_minor < 2) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected at least 2 minor increments, got %0d", expected_minor);
            end
        end
    endtask
    
    // Test 4: pos_slope_no_inc_minor - test when minor doesn't increment
    task test_pos_slope_no_inc_minor;
        integer i;
        integer expected_major, expected_minor;
        integer x0, y0, x1, y1;
        integer delta_major, delta_minor;
        integer eps;
        integer major_goal;
        begin
            test_num = test_num + 1;
            $display("Test %0d: pos_slope_no_inc_minor", test_num);
            
            reset_dut();
            
            // Line from (0,0) to (4,1) - slope 0.25, x-major
            // This will have eps values that don't trigger minor increments
            x0 = 0; y0 = 0;
            x1 = 4; y1 = 1;
            
            start_line(x0, y0, x1, y1);
            
            // Wait for first valid pixel
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No initial valid pixel for no_inc_minor test");
            end
            
            // Check first pixel
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch for no_inc_minor: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Calculate expected values
            delta_major = 4;
            delta_minor = 1;
            eps = 2 * delta_minor - delta_major; // 2*1 - 4 = -2
            major_goal = 4;
            expected_major = 0;
            expected_minor = 0;
            
            // Read pixels
            for (i = 0; i < 4; i++) begin
                read_next_pixel();
                
                expected_major = expected_major + 1;
                if (major_o !== expected_major) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] no_inc_minor major_o mismatch at step %0d: got %0d, expected %0d", i+1, major_o, expected_major);
                end
                
                // Check if minor should increment
                if (eps >= delta_major) begin
                    expected_minor = expected_minor + 1;
                    eps = eps + 2 * delta_minor - 2 * delta_major;
                end else begin
                    eps = eps + 2 * delta_minor;
                end
                
                if (minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] no_inc_minor minor_o mismatch at step %0d: got %0d, expected %0d", i+1, minor_o, expected_minor);
                end
            end
            
            // Verify minor only incremented once (at the end)
            if (expected_minor != 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected exactly 1 minor increment, got %0d", expected_minor);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RASTER_STEP_POS_SLOPE tests");
        
        // Run all tests
        test_pos_slope_x_major_inc();
        test_pos_slope_y_major();
        test_pos_slope_inc_minor();
        test_pos_slope_no_inc_minor();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Global timeout");
    end

endmodule
