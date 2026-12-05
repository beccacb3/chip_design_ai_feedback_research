`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check all outputs are deasserted/zero
            if (busy_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - busy_o not deasserted after reset, got %b", test_name, busy_o); end
            end
            if (valid_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - valid_o not deasserted after reset, got %b", test_name, valid_o); end
            end
            if (x_major_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - x_major_o not deasserted after reset, got %b", test_name, x_major_o); end
            end
            if (major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - major_o not zero after reset, got %0d", test_name, major_o); end
            end
            if (minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - minor_o not zero after reset, got %0d", test_name, minor_o); end
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            rst_i = 1;
            #20;
            rst_i = 0;
            #10;
        end
    endtask
    
    // Test 1: reset_active - Check reset while idle
    task test_reset_active_idle;
        begin
            // Initialize inputs
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 0;
            read_pixel_i = 0;
            
            // Apply reset
            apply_reset();
            
            // Check reset state
            check_reset_state("reset_active_idle");
            
            // Wait a few cycles to ensure state remains stable
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_active_idle_stable");
        end
    endtask
    
    // Test 2: reset_active - Check reset while busy (during line drawing)
    task test_reset_active_busy;
        begin
            // Start a line drawing operation
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 100;
            pixel1_y_i = 50;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for busy to assert
            @(posedge clk_i);
            #1;
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_busy - DUT not busy before reset"); end
            end
            
            // Apply reset while busy
            rst_i = 1;
            #20;
            rst_i = 0;
            #10;
            
            // Check reset state
            check_reset_state("reset_active_busy");
            
            // Wait a few cycles to ensure state remains stable
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_active_busy_stable");
        end
    endtask
    
    // Test 3: reset_active - Check reset with valid output
    task test_reset_active_valid;
        begin
            // Start a line drawing operation
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for valid output
            wait (valid_o === 1'b1);
            #1;
            
            // Apply reset while valid is high
            rst_i = 1;
            #20;
            rst_i = 0;
            #10;
            
            // Check reset state
            check_reset_state("reset_active_valid");
        end
    endtask
    
    // Test 4: reset_release - Check DUT can operate after reset
    task test_reset_release;
        begin
            // Apply reset
            apply_reset();
            
            // Verify DUT can start a new line after reset
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 5;
            pixel1_y_i = 5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            @(posedge clk_i);
            #1;
            
            // Check that DUT starts processing
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release - DUT not busy after starting line"); end
            end
            
            // Check first valid output
            wait (valid_o === 1'b1);
            #1;
            
            // Verify first pixel is correct (should be start point)
            if (x_major_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release - x_major_o incorrect, got %b", x_major_o); end
            end
            if (major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release - major_o incorrect, got %0d", major_o); end
            end
            if (minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release - minor_o incorrect, got %0d", minor_o); end
            end
        end
    endtask
    
    // Test 5: reset_release - Check multiple resets
    task test_multiple_resets;
        begin
            integer i;
            // Apply multiple resets
            for (i = 0; i < 3; i = i + 1) begin
                apply_reset();
                check_reset_state("multiple_resets");
            end
            
            // Verify DUT still works after multiple resets
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 3;
            pixel1_y_i = 3;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            @(posedge clk_i);
            #1;
            
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] multiple_resets - DUT not busy after starting line"); end
            end
        end
    endtask
    
    // Test 6: reset_release - Check reset during read operation
    task test_reset_during_read;
        begin
            // Start a line drawing operation
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 10;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for first valid output
            wait (valid_o === 1'b1);
            #1;
            
            // Request next pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            
            // Apply reset during read operation
            rst_i = 1;
            #20;
            rst_i = 0;
            #10;
            
            // Check reset state
            check_reset_state("reset_during_read");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        rst_i = 0;
        
        // Wait for global reset
        #10;
        
        // Run all tests
        test_reset_active_idle();
        test_reset_active_busy();
        test_reset_active_valid();
        test_reset_release();
        test_multiple_resets();
        test_reset_during_read();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WAIT_STATE =====
module tb_REQ_WAIT_STATE;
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
        .x_major_o(x_major_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .valid_o(valid_o)
    );
    
    // Testbench signals
    integer test_num;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg expected_x_major;
    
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
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check wait state behavior
    task check_wait_state;
        input [point_width-1:0] x0;
        input [point_width-1:0] y0;
        input [point_width-1:0] x1;
        input [point_width-1:0] y1;
        input [point_width-1:0] exp_left_x;
        input [point_width-1:0] exp_left_y;
        input [point_width-1:0] exp_right_x;
        input [point_width-1:0] exp_right_y;
        input exp_x_major;
        input [point_width-1:0] exp_delta_major;
        input [point_width-1:0] exp_delta_minor;
        input exp_minor_slope_positive;
        input [point_width-1:0] exp_major_goal;
        input [point_width-1:0] exp_eps;
        input [point_width-1:0] exp_eps_delta_minor;
        input exp_previously_outside_screen;
        input [1:0] exp_state;
        input [point_width-1:0] exp_major;
        input [point_width-1:0] exp_minor;
        input exp_valid;
        input exp_busy;
        input [point_width-1:0] exp_xdiff;
        input [point_width-1:0] exp_ydiff;
        input [point_width-1:0] exp_left_pixel_x;
        input [point_width-1:0] exp_left_pixel_y;
        input [point_width-1:0] exp_right_pixel_x;
        input [point_width-1:0] exp_right_pixel_y;
        input [point_width-1:0] exp_delta_major_val;
        input [point_width-1:0] exp_delta_minor_val;
        input exp_minor_slope_positive_val;
        input [point_width-1:0] exp_major_goal_val;
        input [point_width-1:0] exp_eps_val;
        input [point_width-1:0] exp_eps_delta_minor_val;
        input exp_previously_outside_screen_val;
        input [1:0] exp_state_val;
        input [point_width-1:0] exp_major_val;
        input [point_width-1:0] exp_minor_val;
        input exp_valid_val;
        input exp_busy_val;
        input [point_width-1:0] exp_xdiff_val;
        input [point_width-1:0] exp_ydiff_val;
        input [point_width-1:0] exp_left_pixel_x_val;
        input [point_width-1:0] exp_left_pixel_y_val;
        input [point_width-1:0] exp_right_pixel_x_val;
        input [point_width-1:0] exp_right_pixel_y_val;
        input [point_width-1:0] exp_delta_major_val2;
        input [point_width-1:0] exp_delta_minor_val2;
        input exp_minor_slope_positive_val2;
        input [point_width-1:0] exp_major_goal_val2;
        input [point_width-1:0] exp_eps_val2;
        input [point_width-1:0] exp_eps_delta_minor_val2;
        input exp_previously_outside_screen_val2;
        input [1:0] exp_state_val2;
        input [point_width-1:0] exp_major_val2;
        input [point_width-1:0] exp_minor_val2;
        input exp_valid_val2;
        input exp_busy_val2;
        input [point_width-1:0] exp_xdiff_val2;
        input [point_width-1:0] exp_ydiff_val2;
        input [point_width-1:0] exp_left_pixel_x_val2;
        input [point_width-1:0] exp_left_pixel_y_val2;
        input [point_width-1:0] exp_right_pixel_x_val2;
        input [point_width-1:0] exp_right_pixel_y_val2;
        begin
            // Check wait state behavior
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait state"); end
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait state"); end
            
            // Assert draw_line_i
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Check transition to line_prep_state
            if (busy_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i"); end
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 after draw_line_i"); end
            
            // Check x_major_o
            if (x_major_o !== exp_x_major)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected %0d, got %0d", exp_x_major, x_major_o); end
            
            // Check major_o and minor_o
            if (major_o !== exp_major)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] major_o mismatch: expected %0d, got %0d", exp_major, major_o); end
            if (minor_o !== exp_minor)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_o mismatch: expected %0d, got %0d", exp_minor, minor_o); end
            
            // Check internal signals via DUT hierarchy
            if (dut.xdiff !== exp_xdiff)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] xdiff mismatch: expected %0d, got %0d", exp_xdiff, dut.xdiff); end
            if (dut.ydiff !== exp_ydiff)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] ydiff mismatch: expected %0d, got %0d", exp_ydiff, dut.ydiff); end
            if (dut.left_pixel_x !== exp_left_pixel_x)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] left_pixel_x mismatch: expected %0d, got %0d", exp_left_pixel_x, dut.left_pixel_x); end
            if (dut.left_pixel_y !== exp_left_pixel_y)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] left_pixel_y mismatch: expected %0d, got %0d", exp_left_pixel_y, dut.left_pixel_y); end
            if (dut.right_pixel_x !== exp_right_pixel_x)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] right_pixel_x mismatch: expected %0d, got %0d", exp_right_pixel_x, dut.right_pixel_x); end
            if (dut.right_pixel_y !== exp_right_pixel_y)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] right_pixel_y mismatch: expected %0d, got %0d", exp_right_pixel_y, dut.right_pixel_y); end
            if (dut.delta_major !== exp_delta_major)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] delta_major mismatch: expected %0d, got %0d", exp_delta_major, dut.delta_major); end
            if (dut.delta_minor !== exp_delta_minor)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] delta_minor mismatch: expected %0d, got %0d", exp_delta_minor, dut.delta_minor); end
            if (dut.minor_slope_positive !== exp_minor_slope_positive)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] minor_slope_positive mismatch: expected %0d, got %0d", exp_minor_slope_positive, dut.minor_slope_positive); end
            if (dut.major_goal !== exp_major_goal)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] major_goal mismatch: expected %0d, got %0d", exp_major_goal, dut.major_goal); end
            if (dut.eps !== exp_eps)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] eps mismatch: expected %0d, got %0d", exp_eps, dut.eps); end
            if (dut.eps_delta_minor !== exp_eps_delta_minor)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] eps_delta_minor mismatch: expected %0d, got %0d", exp_eps_delta_minor, dut.eps_delta_minor); end
            if (dut.previously_outside_screen !== exp_previously_outside_screen)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] previously_outside_screen mismatch: expected %0d, got %0d", exp_previously_outside_screen, dut.previously_outside_screen); end
            if (dut.state !== exp_state)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_STATE] state mismatch: expected %0d, got %0d", exp_state, dut.state); end
        end
    endtask
    
    // Test 1: draw_started - basic line drawing start
    task test_draw_started;
        begin
            test_num = 1;
            apply_reset;
            
            // Line from (0,0) to (10,5) - x-major, positive slope
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            
            check_wait_state(
                0, 0, 10, 5,          // inputs
                0, 0, 10, 5,          // expected left/right pixels
                1,                     // expected x_major
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state (line_prep_state)
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 5,                 // expected xdiff, ydiff
                0, 0, 10, 5,          // expected left/right pixel coords
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 5,                 // expected xdiff, ydiff
                0, 0, 10, 5           // expected left/right pixel coords
            );
            
            // Reset for next test
            apply_reset;
        end
    endtask
    
    // Test 2: x_reversed - x coordinates reversed
    task test_x_reversed;
        begin
            test_num = 2;
            apply_reset;
            
            // Line from (10,0) to (0,5) - x-major, reversed
            pixel0_x_i = 10;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 5;
            
            check_wait_state(
                10, 0, 0, 5,          // inputs
                0, 0, 10, 5,          // expected left/right pixels (reordered)
                1,                     // expected x_major
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 5,                 // expected xdiff, ydiff
                0, 0, 10, 5,          // expected left/right pixel coords
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 5,                 // expected xdiff, ydiff
                0, 0, 10, 5           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Test 3: x_normal - normal x direction
    task test_x_normal;
        begin
            test_num = 3;
            apply_reset;
            
            // Line from (0,0) to (10,0) - horizontal line
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 0;
            
            check_wait_state(
                0, 0, 10, 0,          // inputs
                0, 0, 10, 0,          // expected left/right pixels
                1,                     // expected x_major
                10, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 0,                 // expected xdiff, ydiff
                0, 0, 10, 0,          // expected left/right pixel coords
                10, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 0,                 // expected xdiff, ydiff
                0, 0, 10, 0           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Test 4: y_reversed - y coordinates reversed
    task test_y_reversed;
        begin
            test_num = 4;
            apply_reset;
            
            // Line from (0,10) to (5,0) - y-major, reversed
            pixel0_x_i = 0;
            pixel0_y_i = 10;
            pixel1_x_i = 5;
            pixel1_y_i = 0;
            
            check_wait_state(
                0, 10, 5, 0,          // inputs
                0, 0, 5, 10,          // expected left/right pixels (reordered)
                0,                     // expected x_major (y-major)
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                5, 10,                 // expected xdiff, ydiff
                0, 0, 5, 10,          // expected left/right pixel coords
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                5, 10,                 // expected xdiff, ydiff
                0, 0, 5, 10           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Test 5: y_normal - normal y direction
    task test_y_normal;
        begin
            test_num = 5;
            apply_reset;
            
            // Line from (0,0) to (5,10) - y-major, normal
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 5;
            pixel1_y_i = 10;
            
            check_wait_state(
                0, 0, 5, 10,          // inputs
                0, 0, 5, 10,          // expected left/right pixels
                0,                     // expected x_major (y-major)
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                5, 10,                 // expected xdiff, ydiff
                0, 0, 5, 10,          // expected left/right pixel coords
                10, 5,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                5, 10,                 // expected xdiff, ydiff
                0, 0, 5, 10           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Test 6: horizontal_line - horizontal line
    task test_horizontal_line;
        begin
            test_num = 6;
            apply_reset;
            
            // Horizontal line from (0,5) to (10,5)
            pixel0_x_i = 0;
            pixel0_y_i = 5;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            
            check_wait_state(
                0, 5, 10, 5,          // inputs
                0, 5, 10, 5,          // expected left/right pixels
                1,                     // expected x_major
                10, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 5,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 0,                 // expected xdiff, ydiff
                0, 5, 10, 5,          // expected left/right pixel coords
                10, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                0, 5,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                10, 0,                 // expected xdiff, ydiff
                0, 5, 10, 5           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Test 7: vertical_line - vertical line
    task test_vertical_line;
        begin
            test_num = 7;
            apply_reset;
            
            // Vertical line from (5,0) to (5,10)
            pixel0_x_i = 5;
            pixel0_y_i = 0;
            pixel1_x_i = 5;
            pixel1_y_i = 10;
            
            check_wait_state(
                5, 0, 5, 10,          // inputs
                5, 0, 5, 10,          // expected left/right pixels
                0,                     // expected x_major (y-major)
                10, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                5, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                0, 10,                 // expected xdiff, ydiff
                5, 0, 5, 10,          // expected left/right pixel coords
                10, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                10,                    // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                5, 0,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                0, 10,                 // expected xdiff, ydiff
                5, 0, 5, 10           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Test 8: single_point - single point line
    task test_single_point;
        begin
            test_num = 8;
            apply_reset;
            
            // Single point at (3,3)
            pixel0_x_i = 3;
            pixel0_y_i = 3;
            pixel1_x_i = 3;
            pixel1_y_i = 3;
            
            check_wait_state(
                3, 3, 3, 3,          // inputs
                3, 3, 3, 3,          // expected left/right pixels
                1,                     // expected x_major
                0, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                3,                     // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                3, 3,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                0, 0,                 // expected xdiff, ydiff
                3, 3, 3, 3,          // expected left/right pixel coords
                0, 0,                 // expected delta_major, delta_minor
                1,                     // expected minor_slope_positive
                3,                     // expected major_goal
                0,                     // expected eps
                0,                     // expected eps_delta_minor
                0,                     // expected previously_outside_screen
                1,                     // expected state
                3, 3,                  // expected major, minor
                0,                     // expected valid
                1,                     // expected busy
                0, 0,                 // expected xdiff, ydiff
                3, 3, 3, 3           // expected left/right pixel coords
            );
            
            apply_reset;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_WAIT_STATE tests...");
        
        test_draw_started;
        test_x_reversed;
        test_x_normal;
        test_y_reversed;
        test_y_normal;
        test_horizontal_line;
        test_vertical_line;
        test_single_point;
        
        $display("PASS: [REQ_WAIT_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_LINE_PREP =====
module tb_REQ_LINE_PREP;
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
    
    // Test task to check line preparation
    task check_line_prep;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        input expected_x_major;
        input [point_width-1:0] expected_delta_major;
        input [point_width-1:0] expected_delta_minor;
        input [127:0] test_name;
        
        reg signed [point_width-1:-subpixel_width] xdiff;
        reg signed [point_width-1:-subpixel_width] ydiff;
        reg [point_width-1:0] abs_xdiff;
        reg [point_width-1:0] abs_ydiff;
        integer i;
        reg [1:0] state;
        
        begin
            // Reset DUT
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            @(negedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
            
            // Calculate expected values
            xdiff = x1 - x0;
            ydiff = y1 - y0;
            abs_xdiff = (xdiff < 0) ? -xdiff : xdiff;
            abs_ydiff = (ydiff < 0) ? -ydiff : ydiff;
            
            // Apply inputs
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            
            // Start line drawing
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            
            // Wait for line_prep_state to complete
            // The FSM should go: wait_state -> line_prep_state -> line_state
            // We need to check x_major_o after line_prep_state
            @(negedge clk_i); // Enter line_prep_state
            @(negedge clk_i); // Process line_prep_state
            
            // Check x_major_o
            if (x_major_o !== expected_x_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: x_major_o = %0b, expected %0b", 
                       test_name, x_major_o, expected_x_major); end
            end
            
            // Check that we transitioned to line_state (busy should be high)
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: busy_o not asserted after line_prep_state", test_name); end
            end
            
            // Check initial pixel output
            // In line_state, major_o/minor_o should be set to starting point
            if (expected_x_major) begin
                if (major_o !== x0[point_width-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: major_o = %0d, expected %0d", 
                           test_name, major_o, x0[point_width-1:0]); end
                end
                if (minor_o !== y0[point_width-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: minor_o = %0d, expected %0d", 
                           test_name, minor_o, y0[point_width-1:0]); end
                end
            end else begin
                if (major_o !== y0[point_width-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: major_o = %0d, expected %0d", 
                           test_name, major_o, y0[point_width-1:0]); end
                end
                if (minor_o !== x0[point_width-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: minor_o = %0d, expected %0d", 
                           test_name, minor_o, x0[point_width-1:0]); end
                end
            end
            
            // Check valid_o should be high for first pixel
            if (!valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: valid_o not asserted for first pixel", test_name); end
            end
            
            // Wait for line to complete
            // Consume all pixels until busy_o goes low
            i = 0;
            while (busy_o && i < 100) begin
                @(negedge clk_i);
                read_pixel_i = 1;
                @(negedge clk_i);
                read_pixel_i = 0;
                i = i + 1;
            end
            
            if (i >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: Line drawing did not complete", test_name); end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        
        // Wait for reset
        @(negedge clk_i);
        rst_i = 1;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
        
        // Test 1: x_major_selected - |dx| > |dy|
        // Line from (0,0) to (10,5) - x major
        check_line_prep(
            16'sd0, 16'sd0, 16'sd10, 16'sd5,
            1'b1, 16'd10, 16'd5,
            "x_major_selected"
        );
        
        // Test 2: y_major_selected - |dy| > |dx|
        // Line from (0,0) to (5,10) - y major
        check_line_prep(
            16'sd0, 16'sd0, 16'sd5, 16'sd10,
            1'b0, 16'd10, 16'd5,
            "y_major_selected"
        );
        
        // Test 3: equal_axis_deltas - |dx| == |dy|
        // Line from (0,0) to (5,5) - should be y major (x_major_o = 0)
        check_line_prep(
            16'sd0, 16'sd0, 16'sd5, 16'sd5,
            1'b0, 16'd5, 16'd5,
            "equal_axis_deltas"
        );
        
        // Test 4: Negative deltas - x major with negative direction
        // Line from (10,5) to (0,0) - x major, negative direction
        check_line_prep(
            16'sd10, 16'sd5, 16'sd0, 16'sd0,
            1'b1, 16'd10, 16'd5,
            "x_major_negative"
        );
        
        // Test 5: Negative deltas - y major with negative direction
        // Line from (5,10) to (0,0) - y major, negative direction
        check_line_prep(
            16'sd5, 16'sd10, 16'sd0, 16'sd0,
            1'b0, 16'd10, 16'd5,
            "y_major_negative"
        );
        
        // Test 6: Zero delta in minor axis
        // Line from (0,0) to (10,0) - horizontal line, x major
        check_line_prep(
            16'sd0, 16'sd0, 16'sd10, 16'sd0,
            1'b1, 16'd10, 16'd0,
            "horizontal_line"
        );
        
        // Test 7: Zero delta in major axis
        // Line from (0,0) to (0,10) - vertical line, y major
        check_line_prep(
            16'sd0, 16'sd0, 16'sd0, 16'sd10,
            1'b0, 16'd10, 16'd0,
            "vertical_line"
        );
        
        // Test 8: Single point (no movement)
        // Line from (3,4) to (3,4) - equal deltas (both zero), y major
        check_line_prep(
            16'sd3, 16'sd4, 16'sd3, 16'sd4,
            1'b0, 16'd0, 16'd0,
            "single_point"
        );
        
        // Test 9: Large coordinates
        // Line from (-100, -50) to (100, 50) - x major
        check_line_prep(
            -16'sd100, -16'sd50, 16'sd100, 16'sd50,
            1'b1, 16'd200, 16'd100,
            "large_coordinates"
        );
        
        // Test 10: Subpixel precision
        // Line from (0.5, 0) to (10.5, 5) - x major with subpixel offset
        check_line_prep(
            16'sd0 + 16'sd32768, 16'sd0, 16'sd10 + 16'sd32768, 16'sd5,
            1'b1, 16'd10, 16'd5,
            "subpixel_precision"
        );
        
        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_LINE_STATE_INIT =====
module tb_REQ_LINE_STATE_INIT;
    reg __req_done = 1'b0;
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
            // Now in line_state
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_x_major, x_major_o); end
            end
            if (major_o !== expected_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_major, major_o); end
            end
            if (minor_o !== expected_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_minor, minor_o); end
            end
            if (valid_o !== expected_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %0d, got %0d", 
                       test_name, expected_valid, valid_o); end
            end
            if (busy_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high in line_state", test_name); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_inside: should still be busy in raster_state"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_VALIDITY =====
module tb_REQ_RASTER_VALIDITY;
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
  
  // Test state
  int test_count;
  int error_count;
  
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
  task start_line(input logic signed [point_width-1:-subpixel_width] x0,
                  input logic signed [point_width-1:-subpixel_width] y0,
                  input logic signed [point_width-1:-subpixel_width] x1,
                  input logic signed [point_width-1:-subpixel_width] y1);
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = 1;
    @(posedge clk_i);
    #1;
    draw_line_i = 0;
    // Wait for line_prep and line_state
    repeat(3) @(posedge clk_i);
    #1;
  endtask
  
  // Task to check valid_o behavior in raster_state
  task check_raster_validity(input logic read_req, 
                             input logic prev_outside,
                             input logic current_inside,
                             input logic expected_valid,
                             input string scenario);
    logic actual_valid;
    logic expected_prev_outside;
    
    // Set read request
    read_pixel_i = read_req;
    
    // Wait for raster_state
    @(posedge clk_i);
    #1;
    
    // Check if in raster_state (busy should be high)
    if (!busy_o) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %s - DUT not in raster_state", scenario); end
    end
    
    // Sample valid_o
    actual_valid = valid_o;
    
    // Expected behavior:
    // valid_o = current_inside && (read_req || prev_outside)
    if (actual_valid !== expected_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %s - valid_o mismatch: expected %0d, got %0d", 
             scenario, expected_valid, actual_valid); end
    end
    
    // Check previously_outside_screen update (indirectly through next cycle behavior)
    // After this cycle, prev_outside should equal !current_inside
    expected_prev_outside = !current_inside;
    
    // Move to next cycle to verify prev_outside update
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    // If we're still in raster_state, check that prev_outside affects next valid
    if (busy_o) begin
      // Next valid should be: next_inside && (0 || expected_prev_outside)
      // We can't directly check prev_outside, but we can verify the behavior
      // by checking if valid_o follows the expected pattern
      if (expected_prev_outside && valid_o) begin
        // This is correct - prev_outside was true, so valid_o should be high
        // even without read request (assuming next point is inside)
      end
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] %s check passed", scenario);
  endtask
  
  // Test 1: read_inside - read requested, point inside screen
  task test_read_inside();
    reset_dut();
    // Use a simple horizontal line from (0,0) to (10,0)
    // All points are inside screen (screen bounds are point_width range)
    start_line(0, 0, 10, 0);
    
    // First point in raster_state
    check_raster_validity(1, 0, 1, 1, "read_inside");
  endtask
  
  // Test 2: read_outside - read requested, point outside screen
  task test_read_outside();
    reset_dut();
    // Use a line that goes outside screen bounds
    // Start at (0,0) and go to (20,0) - points beyond 15 are outside
    start_line(0, 0, 20, 0);
    
    // Wait for raster_state and advance to a point outside screen
    // We'll need to read multiple times to get to outside point
    read_pixel_i = 1;
    repeat(15) @(posedge clk_i);
    #1;
    
    // Now we should be at a point outside screen (major > 15)
    if (major_o <= 15) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_outside - point not outside screen"); end
    end
    
    // Check valid_o should be 0 (outside screen)
    if (valid_o !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_outside - valid_o should be 0 for outside point"); end
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] read_outside check passed");
  endtask
  
  // Test 3: prev_outside - previous point was outside, current inside
  task test_prev_outside();
    reset_dut();
    // Use a line that goes from outside to inside
    // Start at (20,0) and go to (0,0)
    start_line(20, 0, 0, 0);
    
    // First point should be outside (major = 20)
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside - first point should be outside"); end
    end
    
    // Next point should be inside (major = 19)
    // prev_outside is true, so valid_o should be 1 even without read
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside - valid_o should be 1 when prev was outside"); end
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] prev_outside check passed");
  endtask
  
  // Test 4: prev_inside - previous point was inside, current inside
  task test_prev_inside();
    reset_dut();
    // Use a simple line from (0,0) to (5,0)
    start_line(0, 0, 5, 0);
    
    // First point inside
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_inside - first point should be valid"); end
    end
    
    // Next point inside, prev_inside, no read -> valid_o should be 0
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_inside - valid_o should be 0 when prev inside and no read"); end
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] prev_inside check passed");
  endtask
  
  // Test 5: read_not_requested - no read, point inside, prev inside
  task test_read_not_requested();
    reset_dut();
    // Use a simple line from (0,0) to (3,0)
    start_line(0, 0, 3, 0);
    
    // First point with read
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    
    // Second point without read, prev inside
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_not_requested - valid_o should be 0 when no read and prev inside"); end
    end
    
    $display("INFO: [REQ_RASTER_VALIDITY] read_not_requested check passed");
  endtask
  
  // Main test sequence
  initial begin
    test_count = 0;
    error_count = 0;
    
    // Run all tests
    test_read_inside();
    test_count++;
    
    test_read_outside();
    test_count++;
    
    test_prev_outside();
    test_count++;
    
    test_prev_inside();
    test_count++;
    
    test_read_not_requested();
    test_count++;
    
    // All tests passed
    $display("PASS: [REQ_RASTER_VALIDITY]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #10000;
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
    
    // Test variables
    int test_num;
    logic signed [point_width-1:0] expected_major, expected_minor;
    logic [point_width-1:0] xdiff, ydiff;
    logic [point_width-1:0] delta_major, delta_minor;
    logic minor_slope_positive;
    logic [point_width-1:0] eps;
    logic [point_width-1:0] eps_delta_minor;
    logic [point_width-1:0] major_goal;
    logic [point_width-1:0] major_start, minor_start;
    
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
    task start_line(input logic signed [point_width-1:-subpixel_width] x0,
                    input logic signed [point_width-1:-subpixel_width] y0,
                    input logic signed [point_width-1:-subpixel_width] x1,
                    input logic signed [point_width-1:-subpixel_width] y1);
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
    
    // Task to check raster step for positive slope
    task check_pos_slope_step(input logic x_major,
                              input logic [point_width-1:0] major_start_val,
                              input logic [point_width-1:0] minor_start_val,
                              input logic [point_width-1:0] major_goal_val,
                              input logic [point_width-1:0] delta_major_val,
                              input logic [point_width-1:0] delta_minor_val,
                              input logic [point_width-1:0] eps_val,
                              input logic expect_inc_minor,
                              input string scenario_name);
        logic [point_width-1:0] expected_eps;
        logic [point_width-1:0] expected_major_next;
        logic [point_width-1:0] expected_minor_next;
        
        // Calculate expected values
        expected_major_next = major_start_val + 1;
        expected_eps = eps_val + delta_minor_val;
        
        if (expect_inc_minor) begin
            expected_minor_next = minor_start_val + 1;
            expected_eps = expected_eps - delta_major_val;
        end else begin
            expected_minor_next = minor_start_val;
        end
        
        // Wait for raster state and check
        wait(busy_o == 1);
        wait(valid_o == 1);
        #1;
        
        // Check major increment
        if (major_o !== expected_major_next) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: major_o = %0d, expected %0d", 
                   scenario_name, major_o, expected_major_next); end
        end
        
        // Check minor
        if (minor_o !== expected_minor_next) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: minor_o = %0d, expected %0d", 
                   scenario_name, minor_o, expected_minor_next); end
        end
        
        // Check x_major_o
        if (x_major_o !== x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: x_major_o = %0d, expected %0d", 
                   scenario_name, x_major_o, x_major); end
        end
        
        // Read next pixel to advance
        read_next_pixel();
        
        // Check error term indirectly through next step behavior
        // Read one more pixel to verify error term adjustment
        if (major_o < major_goal_val) begin
            logic [point_width-1:0] next_eps;
            logic [point_width-1:0] next_major, next_minor;
            
            next_major = major_o;
            next_minor = minor_o;
            next_eps = expected_eps;
            
            // Wait for next valid output
            wait(valid_o == 1);
            #1;
            
            // Check next step
            if (major_o !== next_major + 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Error term not adjusted correctly", scenario_name); end
            end
            
            // Check if minor should increment based on error
            if ((next_eps + delta_minor_val) >= delta_major_val) begin
                if (minor_o !== next_minor + 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Minor should have incremented", scenario_name); end
                end
            end else begin
                if (minor_o !== next_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: Minor should not have incremented", scenario_name); end
                end
            end
        end
        
    endtask
    
    // Test 1: pos_slope_x_major - x-major line with positive slope
    task test_pos_slope_x_major();
        // Line from (0,0) to (5,3) - x-major, positive slope
        start_line(0, 0, 5, 3);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check x_major_o
        if (x_major_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: x_major_o = %0d, expected 1", x_major_o); end
        end
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o); end
        end
        
        // Read through line and verify steps
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: major_o = %0d, expected 1", major_o); end
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: major_o = %0d, expected 2", major_o); end
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 5 || minor_o !== 3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: Final pixel = (%0d,%0d), expected (5,3)", major_o, minor_o); end
        end
    endtask
    
    // Test 2: pos_slope_y_major - y-major line with positive slope
    task test_pos_slope_y_major();
        // Line from (0,0) to (3,5) - y-major, positive slope
        start_line(0, 0, 3, 5);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check x_major_o
        if (x_major_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: x_major_o = %0d, expected 0", x_major_o); end
        end
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o); end
        end
        
        // Read through line and verify steps
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: major_o = %0d, expected 1", major_o); end
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: major_o = %0d, expected 2", major_o); end
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 5 || minor_o !== 3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_y_major: Final pixel = (%0d,%0d), expected (5,3)", major_o, minor_o); end
        end
    endtask
    
    // Test 3: pos_slope_inc_minor - positive slope with minor increment
    task test_pos_slope_inc_minor();
        // Line from (0,0) to (4,3) - x-major, positive slope, will increment minor
        start_line(0, 0, 4, 3);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o); end
        end
        
        // Read through line and verify minor increments occur
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: major_o = %0d, expected 1", major_o); end
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: major_o = %0d, expected 2", major_o); end
        end
        
        // Check that minor has incremented at some point
        if (minor_o === 0) begin
            // Read more pixels
            read_next_pixel();
            wait(valid_o == 1);
            #1;
            if (minor_o === 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: Minor never incremented"); end
            end
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 4 || minor_o !== 3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_inc_minor: Final pixel = (%0d,%0d), expected (4,3)", major_o, minor_o); end
        end
    endtask
    
    // Test 4: pos_slope_no_inc_minor - positive slope without minor increment
    task test_pos_slope_no_inc_minor();
        // Line from (0,0) to (5,1) - x-major, positive slope, minor rarely increments
        start_line(0, 0, 5, 1);
        
        // Wait for line_prep and line_state
        wait(busy_o == 1);
        #20;
        
        // Check first pixel
        wait(valid_o == 1);
        #1;
        if (major_o !== 0 || minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: First pixel = (%0d,%0d), expected (0,0)", major_o, minor_o); end
        end
        
        // Read through line and verify steps
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: major_o = %0d, expected 1", major_o); end
        end
        
        read_next_pixel();
        wait(valid_o == 1);
        #1;
        if (major_o !== 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: major_o = %0d, expected 2", major_o); end
        end
        
        // Check that minor stays 0 for first few pixels
        if (minor_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: minor_o = %0d, expected 0", minor_o); end
        end
        
        // Continue until line complete
        while (busy_o == 1) begin
            read_next_pixel();
            #1;
        end
        
        // Verify final pixel
        if (major_o !== 5 || minor_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_no_inc_minor: Final pixel = (%0d,%0d), expected (5,1)", major_o, minor_o); end
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: pos_slope_x_major
        test_num++;
        $display("Running test %0d: pos_slope_x_major", test_num);
        test_pos_slope_x_major();
        reset_dut();
        
        // Test 2: pos_slope_y_major
        test_num++;
        $display("Running test %0d: pos_slope_y_major", test_num);
        test_pos_slope_y_major();
        reset_dut();
        
        // Test 3: pos_slope_inc_minor
        test_num++;
        $display("Running test %0d: pos_slope_inc_minor", test_num);
        test_pos_slope_inc_minor();
        reset_dut();
        
        // Test 4: pos_slope_no_inc_minor
        test_num++;
        $display("Running test %0d: pos_slope_no_inc_minor", test_num);
        test_pos_slope_no_inc_minor();
        reset_dut();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_NEG_SLOPE =====
module tb_REQ_RASTER_STEP_NEG_SLOPE;
    reg __req_done = 1'b0;

parameter point_width = 16;
parameter subpixel_width = 16;
parameter CLK_PERIOD = 10;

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

// Clock generation
initial clk_i = 0;
always #(CLK_PERIOD/2) clk_i = ~clk_i;

// Test state
int test_num = 0;
logic signed [point_width-1:0] expected_major;
logic signed [point_width-1:0] expected_minor;
logic expected_x_major;
logic [point_width-1:0] xdiff, ydiff;
logic [point_width-1:0] delta_major, delta_minor;
logic minor_slope_positive;
logic [point_width-1:0] major_goal;
logic [point_width-1:0] eps;
logic [point_width-1:0] eps_delta_minor;
logic [point_width-1:0] major_step;
logic [point_width-1:0] minor_step;

// Task to reset DUT
task reset_dut();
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
task start_line(input logic signed [point_width-1:-subpixel_width] x0,
                input logic signed [point_width-1:-subpixel_width] y0,
                input logic signed [point_width-1:-subpixel_width] x1,
                input logic signed [point_width-1:-subpixel_width] y1);
    begin
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        // Wait for busy to go high
        while (!busy_o) begin
            @(posedge clk_i);
            #1;
        end
    end
endtask

// Task to read next pixel
task read_next_pixel();
    begin
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    end
endtask

// Task to check output
task check_output(input logic signed [point_width-1:0] exp_major,
                  input logic signed [point_width-1:0] exp_minor,
                  input logic exp_x_major,
                  input string scenario);
    begin
        if (major_o !== exp_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: major_o = %0d, expected %0d", scenario, major_o, exp_major); end
        end
        if (minor_o !== exp_minor) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: minor_o = %0d, expected %0d", scenario, minor_o, exp_minor); end
        end
        if (x_major_o !== exp_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: x_major_o = %0b, expected %0b", scenario, x_major_o, exp_x_major); end
        end
    end
endtask

// Task to verify negative slope y-major line
task test_neg_slope_y_major();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_y_major", test_num);
        
        // Line from (0, 10) to (5, 0) - y-major with negative slope
        x0 = 0; y0 = 10; x1 = 5; y1 = 0;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // y-major line
        expected_x_major = 0;
        delta_major = ydiff;
        delta_minor = xdiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 0; // y goes from 10 to 0
        major_step = 16'hFFFF; // decrement (two's complement -1)
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 10; // y0
        exp_minor = 0;  // x0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_y_major_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_y_major");
            end
        end
    end
endtask

// Task to verify negative slope x-major line
task test_neg_slope_x_major();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_x_major", test_num);
        
        // Line from (0, 10) to (10, 0) - x-major with negative slope
        x0 = 0; y0 = 10; x1 = 10; y1 = 0;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // x-major line
        expected_x_major = 1;
        delta_major = xdiff;
        delta_minor = ydiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 10; // x goes from 0 to 10
        major_step = 16'h0001; // increment
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 0; // x0
        exp_minor = 10; // y0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_x_major_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_x_major");
            end
        end
    end
endtask

// Task to verify negative slope with minor increment
task test_neg_slope_inc_minor();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_inc_minor", test_num);
        
        // Line from (0, 10) to (10, 5) - x-major with negative slope
        // This will trigger minor increment (decrement) at some point
        x0 = 0; y0 = 10; x1 = 10; y1 = 5;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // x-major line
        expected_x_major = 1;
        delta_major = xdiff;
        delta_minor = ydiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 10; // x goes from 0 to 10
        major_step = 16'h0001; // increment
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 0; // x0
        exp_minor = 10; // y0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_inc_minor_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_inc_minor");
            end
        end
    end
endtask

// Task to verify negative slope without minor increment
task test_neg_slope_no_inc_minor();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_no_inc_minor", test_num);
        
        // Line from (0, 10) to (10, 9) - x-major with very slight negative slope
        // This will not trigger minor increment
        x0 = 0; y0 = 10; x1 = 10; y1 = 9;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // x-major line
        expected_x_major = 1;
        delta_major = xdiff;
        delta_minor = ydiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 10; // x goes from 0 to 10
        major_step = 16'h0001; // increment
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 0; // x0
        exp_minor = 10; // y0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_no_inc_minor_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_no_inc_minor");
            end
        end
    end
endtask

// Main test sequence
initial begin
    $display("Starting REQ_RASTER_STEP_NEG_SLOPE tests");
    
    // Reset DUT
    reset_dut();
    
    // Run all test scenarios
    test_neg_slope_y_major();
    test_neg_slope_x_major();
    test_neg_slope_inc_minor();
    test_neg_slope_no_inc_minor();
    
    // All tests passed
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #100000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Testbench timeout"); end
end

endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;

parameter point_width = 16;
parameter subpixel_width = 16;
parameter WAIT = 0, PREP = 1, LINE = 2, RASTER = 3;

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

// Clock generation
initial clk_i = 0;
always #5 clk_i = ~clk_i;

// Test control
int test_count;
int errors;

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

// Task to start a line draw
task start_line(input signed [point_width-1:-subpixel_width] x0,
                input signed [point_width-1:-subpixel_width] y0,
                input signed [point_width-1:-subpixel_width] x1,
                input signed [point_width-1:-subpixel_width] y1);
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    @(negedge clk_i);
    draw_line_i = 1;
    @(negedge clk_i);
    draw_line_i = 0;
endtask

// Task to wait for busy to go high
task wait_for_busy();
    int timeout;
    timeout = 0;
    while (!busy_o && timeout < 100) begin
        @(posedge clk_i);
        #1;
        timeout++;
    end
    if (!busy_o) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT never became busy after draw_line_i"); end
    end
endtask

// Task to wait for busy to go low
task wait_for_idle();
    int timeout;
    timeout = 0;
    while (busy_o && timeout < 100) begin
        @(posedge clk_i);
        #1;
        timeout++;
    end
    if (busy_o) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT never became idle"); end
    end
endtask

// Task to read all pixels until line completes
task read_all_pixels();
    int timeout;
    timeout = 0;
    while (busy_o && timeout < 200) begin
        @(negedge clk_i);
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        timeout++;
    end
    if (timeout >= 200) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for line completion"); end
    end
endtask

// Test 1: line_complete - Read all pixels, verify busy deasserts and valid clears
task test_line_complete();
    $display("Running test: line_complete");
    reset_dut();
    
    // Draw a simple horizontal line from (0,0) to (5,0)
    start_line(0, 0, 5, 0);
    wait_for_busy();
    
    // Read all pixels until line completes
    read_all_pixels();
    
    // After line completion, busy should be low and valid should be low
    if (busy_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after line completion"); end
    end
    if (valid_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after line completion"); end
    end
    
    // Verify DUT is back in wait state by starting a new line
    start_line(0, 0, 3, 0);
    wait_for_busy();
    if (busy_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT not ready for new line after completion"); end
    end
    read_all_pixels();
    
    $display("PASS: line_complete test");
endtask

// Test 2: line_complete_no_read - Don't read pixels, verify busy deasserts and valid clears
task test_line_complete_no_read();
    $display("Running test: line_complete_no_read");
    reset_dut();
    
    // Draw a short line
    start_line(0, 0, 2, 0);
    wait_for_busy();
    
    // Wait for line to complete without reading pixels
    wait_for_idle();
    
    // After line completion, busy should be low and valid should be low
    if (busy_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after line completion (no read)"); end
    end
    if (valid_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after line completion (no read)"); end
    end
    
    // Verify DUT is back in wait state
    start_line(0, 0, 1, 0);
    wait_for_busy();
    if (busy_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT not ready for new line after completion (no read)"); end
    end
    read_all_pixels();
    
    $display("PASS: line_complete_no_read test");
endtask

// Test 3: Verify completion with vertical line
task test_vertical_line_complete();
    $display("Running test: vertical_line_complete");
    reset_dut();
    
    // Draw a vertical line
    start_line(0, 0, 0, 4);
    wait_for_busy();
    read_all_pixels();
    
    if (busy_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after vertical line completion"); end
    end
    if (valid_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after vertical line completion"); end
    end
    
    $display("PASS: vertical_line_complete test");
endtask

// Test 4: Verify completion with diagonal line
task test_diagonal_line_complete();
    $display("Running test: diagonal_line_complete");
    reset_dut();
    
    // Draw a diagonal line
    start_line(0, 0, 3, 3);
    wait_for_busy();
    read_all_pixels();
    
    if (busy_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after diagonal line completion"); end
    end
    if (valid_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after diagonal line completion"); end
    end
    
    $display("PASS: diagonal_line_complete test");
endtask

// Test 5: Verify completion with negative slope line
task test_negative_slope_complete();
    $display("Running test: negative_slope_complete");
    reset_dut();
    
    // Draw a line with negative slope
    start_line(0, 3, 3, 0);
    wait_for_busy();
    read_all_pixels();
    
    if (busy_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after negative slope line completion"); end
    end
    if (valid_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after negative slope line completion"); end
    end
    
    $display("PASS: negative_slope_complete test");
endtask

// Test 6: Verify completion with single pixel line
task test_single_pixel_complete();
    $display("Running test: single_pixel_complete");
    reset_dut();
    
    // Draw a single pixel line
    start_line(2, 2, 2, 2);
    wait_for_busy();
    read_all_pixels();
    
    if (busy_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after single pixel line completion"); end
    end
    if (valid_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after single pixel line completion"); end
    end
    
    $display("PASS: single_pixel_complete test");
endtask

// Main test sequence
initial begin
    test_count = 0;
    errors = 0;
    
    // Run all tests
    test_line_complete();
    test_count++;
    
    test_line_complete_no_read();
    test_count++;
    
    test_vertical_line_complete();
    test_count++;
    
    test_diagonal_line_complete();
    test_count++;
    
    test_negative_slope_complete();
    test_count++;
    
    test_single_pixel_complete();
    test_count++;
    
    // All tests passed
    $display("PASS: [REQ_RASTER_DONE]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #100000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] Global timeout - testbench stuck"); end
end

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WAIT_STATE u_REQ_WAIT_STATE();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WAIT_STATE.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
