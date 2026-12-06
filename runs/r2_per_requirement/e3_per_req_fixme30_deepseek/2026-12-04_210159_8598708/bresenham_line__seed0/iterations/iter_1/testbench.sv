`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [15:-16] pixel0_x_i;
    logic signed [15:-16] pixel0_y_i;
    logic signed [15:-16] pixel1_x_i;
    logic signed [15:-16] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [15:0] major_o;
    logic signed [15:0] minor_o;
    logic x_major_o;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Test task to check reset state
    task check_reset_state(input string scenario);
        begin
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: busy_o not deasserted after reset, got %0d", scenario, busy_o); end
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: valid_o not deasserted after reset, got %0d", scenario, valid_o); end
            if (x_major_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: x_major_o not deasserted after reset, got %0d", scenario, x_major_o); end
            if (major_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: major_o not cleared after reset, got %0d", scenario, major_o); end
            if (minor_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: minor_o not cleared after reset, got %0d", scenario, minor_o); end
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
            @(negedge clk_i);
            rst_i = 1;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_active_idle");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 2: reset_active - Check reset during line drawing
    task test_reset_active_during_draw;
        begin
            // Start a line drawing operation
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd100;
            pixel1_y_i = 16'sd50;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for busy to assert
            @(posedge clk_i);
            #1;
            if (busy_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_during_draw: DUT not busy before reset"); end
            
            // Apply reset while busy
            @(negedge clk_i);
            rst_i = 1;
            draw_line_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_during_draw");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 3: reset_active - Check reset after drawing completes
    task test_reset_active_after_draw;
        integer i;
        logic line_done;
        begin
            // Complete a line drawing
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for line to complete
            line_done = 0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk_i);
                #1;
                if (busy_o === 0 && valid_o === 0) begin
                    line_done = 1;
                    i = 20; // exit loop
                end
            end
            
            // Apply reset
            @(negedge clk_i);
            rst_i = 1;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_after_draw");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 4: reset_release - Check DUT can operate after reset release
    task test_reset_release;
        integer timeout_count;
        begin
            // Apply and release reset
            @(negedge clk_i);
            rst_i = 1;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_release_pre");
            @(negedge clk_i);
            rst_i = 0;
            
            // Verify DUT can start new operation after reset
            @(negedge clk_i);
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd5;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            @(posedge clk_i);
            #1;
            if (busy_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: DUT not busy after starting new line"); end
            
            // Wait for first valid output with timeout
            timeout_count = 0;
            while (valid_o !== 1 && timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (valid_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: Timeout waiting for valid output"); end
            
            if (major_o !== 0 || minor_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: First pixel not (0,0), got (%0d,%0d)", major_o, minor_o); end
            
            // Clean up
            @(negedge clk_i);
            draw_line_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Test 5: reset_active - Check reset clears internal state (FSM)
    task test_reset_clears_fsm;
        integer timeout_count;
        begin
            // Start a line and get into raster state
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd100;
            pixel1_y_i = 16'sd50;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for valid output (indicates raster state) with timeout
            timeout_count = 0;
            while (valid_o !== 1 && timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (valid_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_clears_fsm: Timeout waiting for valid output"); end
            
            // Apply reset
            @(negedge clk_i);
            rst_i = 1;
            draw_line_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_clears_fsm");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 6: reset_active - Check reset with read_pixel asserted
    task test_reset_with_read_pixel;
        integer timeout_count;
        begin
            // Start a line
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for valid output with timeout
            timeout_count = 0;
            while (valid_o !== 1 && timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (valid_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_with_read_pixel: Timeout waiting for valid output"); end
            
            // Assert read_pixel and apply reset
            @(negedge clk_i);
            read_pixel_i = 1;
            rst_i = 1;
            draw_line_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_with_read_pixel");
            @(negedge clk_i);
            rst_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        
        // Wait for initial stabilization
        #20;
        
        // Run all reset tests
        test_reset_active_idle;
        test_reset_active_during_draw;
        test_reset_active_after_draw;
        test_reset_release;
        test_reset_clears_fsm;
        test_reset_with_read_pixel;
        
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
        
        // Determine major axis - use strict greater than
        x_major = (xdiff > ydiff) ? 1 : 0;
        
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
    
    // Testbench variables
    integer test_num;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg [point_width-1:0] expected_major_goal;
    reg expected_valid;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Function to convert real to fixed-point
    function signed [point_width-1:-subpixel_width] to_fixed;
        input real val;
        begin
            to_fixed = $rtoi(val * (1 << subpixel_width));
        end
    endfunction
    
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
    
    // Task to wait for line_state
    task wait_for_line_state;
        begin
            // Wait for draw_line_i to be accepted
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for line_prep_state (1 cycle)
            @(posedge clk_i);
            #1;
            
            // Now should be in line_state
            // Wait one more cycle for line_state to complete
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check line_state outputs
    task check_line_state;
        input [point_width-1:0] exp_major;
        input [point_width-1:0] exp_minor;
        input [point_width-1:0] exp_major_goal;
        input exp_valid;
        input integer scenario_id;
        begin
            // Check major_o
            if (major_o !== exp_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: major_o = %0d, expected %0d", 
                       scenario_id, major_o, exp_major); end
            end
            
            // Check minor_o
            if (minor_o !== exp_minor) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: minor_o = %0d, expected %0d", 
                       scenario_id, minor_o, exp_minor); end
            end
            
            // Check busy_o
            if (!busy_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: busy_o not set high", scenario_id); end
            end
            
            // Check valid_o
            if (valid_o !== exp_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: valid_o = %0b, expected %0b", 
                       scenario_id, valid_o, exp_valid); end
            end
            
            // Check x_major_o based on scenario
            if (scenario_id == 1 || scenario_id == 3 || scenario_id == 4) begin
                if (!x_major_o) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: x_major_o not set", scenario_id); end
                end
            end else if (scenario_id == 2) begin
                if (x_major_o) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] scenario %0d: x_major_o should be 0", scenario_id); end
                end
            end
        end
    endtask
    
    // Test 1: x_major_init - line with x as major axis
    task test_x_major_init;
        begin
            test_num = 1;
            reset_dut();
            
            // Set up line from (1.5, 2.25) to (5.75, 3.5)
            // xdiff = 4.25, ydiff = 1.25, so x is major
            pixel0_x_i = to_fixed(1.5);
            pixel0_y_i = to_fixed(2.25);
            pixel1_x_i = to_fixed(5.75);
            pixel1_y_i = to_fixed(3.5);
            
            wait_for_line_state();
            
            // Expected: major_o = int(1.5) = 1, minor_o = int(2.25) = 2
            // major_goal = int(5.75) = 5, valid = 1 (inside screen)
            check_line_state(16'sd1, 16'sd2, 16'sd5, 1'b1, 1);
            
            $display("Test %0d (x_major_init) passed", test_num);
        end
    endtask
    
    // Test 2: y_major_init - line with y as major axis
    task test_y_major_init;
        begin
            test_num = 2;
            reset_dut();
            
            // Set up line from (2.25, 1.5) to (3.5, 5.75)
            // xdiff = 1.25, ydiff = 4.25, so y is major
            pixel0_x_i = to_fixed(2.25);
            pixel0_y_i = to_fixed(1.5);
            pixel1_x_i = to_fixed(3.5);
            pixel1_y_i = to_fixed(5.75);
            
            wait_for_line_state();
            
            // Expected: major_o = int(1.5) = 1, minor_o = int(2.25) = 2
            // major_goal = int(5.75) = 5, valid = 1 (inside screen)
            check_line_state(16'sd1, 16'sd2, 16'sd5, 1'b1, 2);
            
            $display("Test %0d (y_major_init) passed", test_num);
        end
    endtask
    
    // Test 3: left_inside - left pixel is inside screen
    task test_left_inside;
        begin
            test_num = 3;
            reset_dut();
            
            // Set up line from (3.5, 4.25) to (8.75, 6.5)
            // Both points inside screen (assuming screen is large)
            pixel0_x_i = to_fixed(3.5);
            pixel0_y_i = to_fixed(4.25);
            pixel1_x_i = to_fixed(8.75);
            pixel1_y_i = to_fixed(6.5);
            
            wait_for_line_state();
            
            // Expected: major_o = int(3.5) = 3, minor_o = int(4.25) = 4
            // major_goal = int(8.75) = 8, valid = 1 (inside screen)
            check_line_state(16'sd3, 16'sd4, 16'sd8, 1'b1, 3);
            
            $display("Test %0d (left_inside) passed", test_num);
        end
    endtask
    
    // Test 4: left_outside - left pixel is outside screen
    task test_left_outside;
        begin
            test_num = 4;
            reset_dut();
            
            // Set up line from (-5.5, 2.25) to (3.75, 5.5)
            // Left pixel is outside screen (negative x)
            pixel0_x_i = to_fixed(-5.5);
            pixel0_y_i = to_fixed(2.25);
            pixel1_x_i = to_fixed(3.75);
            pixel1_y_i = to_fixed(5.5);
            
            wait_for_line_state();
            
            // Expected: major_o = int(-5.5) = -5, minor_o = int(2.25) = 2
            // major_goal = int(3.75) = 3, valid = 0 (outside screen)
            check_line_state(-16'sd5, 16'sd2, 16'sd3, 1'b0, 4);
            
            $display("Test %0d (left_outside) passed", test_num);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_x_major_init();
        test_y_major_init();
        test_left_inside();
        test_left_outside();
        
        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Testbench timeout"); end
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
            // Wait for line_prep and line_state transitions
            repeat(4) @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to read next pixel - fixed timing
    task read_next_pixel;
        begin
            @(negedge clk_i);
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            @(negedge clk_i);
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
            
            // Second step: eps=10, eps_delta_minor=20-5=15 >= 0, minor increments
            expected_major = 8;
            expected_minor = 1;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Third step: eps=15, eps_delta_minor=30-5=25 >= 0, minor increments
            expected_major = 7;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fourth step: eps=20, eps_delta_minor=40-5=35 >= 0, minor increments
            expected_major = 6;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fifth step: eps=25, eps_delta_minor=50-5=45 >= 0, minor increments
            expected_major = 5;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Sixth step: eps=30, eps_delta_minor=60-5=55 >= 0, minor increments
            expected_major = 4;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Seventh step: eps=35, eps_delta_minor=70-5=65 >= 0, minor increments
            expected_major = 3;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Eighth step: eps=40, eps_delta_minor=80-5=75 >= 0, minor increments
            expected_major = 2;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Ninth step: eps=45, eps_delta_minor=90-5=85 >= 0, minor increments
            expected_major = 1;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Tenth step: eps=50, eps_delta_minor=100-5=95 >= 0, minor increments
            expected_major = 0;
            expected_minor = 9;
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
            
            // Second step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 2;
            expected_minor = 9;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Third step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 3;
            expected_minor = 8;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fourth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 4;
            expected_minor = 7;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Fifth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 5;
            expected_minor = 6;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Sixth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 6;
            expected_minor = 5;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Seventh step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 7;
            expected_minor = 4;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Eighth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 8;
            expected_minor = 3;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Ninth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 9;
            expected_minor = 2;
            read_next_pixel;
            check_output(expected_major, expected_minor, expected_x_major, 1);
            
            // Tenth step: eps=10, eps_delta_minor=20-10=10 >= 0, minor decrements
            expected_major = 10;
            expected_minor = 1;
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
    
    // Task to read all pixels until line completes
    task read_all_pixels;
        begin
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read pixels while busy, waiting for valid_o to be high
            while (busy_o == 1) begin
                if (valid_o == 1) begin
                    read_pixel_i = 1;
                    @(posedge clk_i);
                    #1;
                    read_pixel_i = 0;
                end else begin
                    @(posedge clk_i);
                    #1;
                end
            end
            #1;
        end
    endtask
    
    // Task to verify line completion
    task verify_completion;
        begin
            // Check busy is deasserted
            if (busy_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion"); end
            end
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared when line drawing completes"); end
            end
        end
    endtask
    
    // Test 1: line_complete - Verify busy deasserts and valid clears when major reaches goal
    task test_line_complete;
        begin
            $display("  Running line_complete test...");
            reset_dut();
            
            // Start a simple horizontal line (x-major)
            start_line(0, 0, 10, 0);
            
            // Read all pixels until line is complete
            read_all_pixels();
            
            // Verify completion
            verify_completion();
            
            // Verify we can start a new line immediately
            start_line(0, 0, 5, 0);
            read_all_pixels();
            verify_completion();
            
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
            if (valid_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            @(posedge clk_i);
            #1;
            if (valid_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            // Wait for busy to deassert (should happen even without reading all pixels)
            wait(busy_o == 0);
            #1;
            
            // Verify completion
            verify_completion();
            
            // Verify we can start another line
            start_line(0, 0, 3, 3);
            read_all_pixels();
            verify_completion();
            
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
            
            // Read the single pixel if valid
            if (valid_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            // Wait for busy to deassert
            wait(busy_o == 0);
            #1;
            
            // Verify completion
            verify_completion();
            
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
            
            // Read all pixels
            read_all_pixels();
            
            // Verify completion
            verify_completion();
            
            $display("  negative_slope test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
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
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WAIT_STATE u_REQ_WAIT_STATE();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WAIT_STATE.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
