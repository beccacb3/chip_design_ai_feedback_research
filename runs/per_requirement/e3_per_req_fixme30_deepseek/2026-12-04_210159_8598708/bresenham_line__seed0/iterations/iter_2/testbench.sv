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
    
    // Task to apply reset and check
    task apply_reset_and_check(input string scenario);
        begin
            @(negedge clk_i);
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state(scenario);
            @(negedge clk_i);
            rst_i = 0;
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
            
            apply_reset_and_check("reset_active_idle");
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
            
            apply_reset_and_check("reset_during_draw");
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
            
            apply_reset_and_check("reset_after_draw");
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
            
            // Wait for busy to assert (indicates FSM is active)
            timeout_count = 0;
            while (busy_o !== 1 && timeout_count < 10) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (busy_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_clears_fsm: DUT not busy before reset"); end
            
            apply_reset_and_check("reset_clears_fsm");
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
            
            // Wait for busy to assert
            timeout_count = 0;
            while (busy_o !== 1 && timeout_count < 10) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (busy_o !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_with_read_pixel: DUT not busy before reset"); end
            
            // Assert read_pixel and apply reset
            @(negedge clk_i);
            read_pixel_i = 1;
            apply_reset_and_check("reset_with_read_pixel");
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
    reg signed [point_width-1:0] expected_major;
    reg signed [point_width-1:0] expected_minor;
    reg signed [point_width-1:0] expected_major_goal;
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
        input signed [point_width-1:0] exp_major;
        input signed [point_width-1:0] exp_minor;
        input signed [point_width-1:0] exp_major_goal;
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
            
            // Expected: major_o = int(-5.5) = -6, minor_o = int(2.25) = 2
            // major_goal = int(3.75) = 3, valid = 0 (outside screen)
            check_line_state(-16'sd6, 16'sd2, 16'sd3, 1'b0, 4);
            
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

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_STATE_INIT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
