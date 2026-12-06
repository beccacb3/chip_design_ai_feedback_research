`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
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
    
    // Test task to check reset state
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
    
    // Test 1: Reset active - check outputs are cleared
    task test_reset_active;
        begin
            // Initialize inputs
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 0;
            read_pixel_i = 0;
            
            // Apply reset
            rst_i = 1;
            @(posedge clk_i);
            #1; // Wait for outputs to settle
            
            check_reset_state("reset_active");
            
            // Keep reset active for multiple cycles
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_active_multiple_cycles");
        end
    endtask
    
    // Test 2: Reset release - check module stays in reset state
    task test_reset_release;
        begin
            // Release reset
            rst_i = 0;
            @(posedge clk_i);
            #1;
            
            // Check outputs remain in reset state
            check_reset_state("reset_release");
            
            // Wait a few more cycles to ensure no spurious activity
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_release_stable");
        end
    endtask
    
    // Test 3: Reset during operation - start a line then reset
    task test_reset_during_operation;
        begin
            // Start a line drawing operation
            rst_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 32'sd100;
            pixel1_y_i = 32'sd50;
            draw_line_i = 1;
            
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for module to become busy
            wait (busy_o === 1'b1);
            #1;
            
            // Assert reset while busy
            rst_i = 1;
            @(posedge clk_i);
            #1;
            
            check_reset_state("reset_during_operation");
            
            // Keep reset active
            repeat (2) @(posedge clk_i);
            #1;
            check_reset_state("reset_during_operation_stable");
        end
    endtask
    
    // Test 4: Reset after operation completes
    task test_reset_after_operation;
        begin
            // Complete a line drawing operation
            rst_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 32'sd10;
            pixel1_y_i = 32'sd5;
            draw_line_i = 1;
            
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
            
            // Wait for operation to complete
            wait (busy_o === 1'b0);
            #1;
            
            // Assert reset
            rst_i = 1;
            @(posedge clk_i);
            #1;
            
            check_reset_state("reset_after_operation");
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
        
        // Wait for global reset
        #20;
        
        // Run tests
        test_reset_active();
        test_reset_release();
        test_reset_during_operation();
        test_reset_after_operation();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_LINE_PREP =====
module tb_REQ_LINE_PREP;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [15:0] pixel0_x_i;
    logic signed [15:0] pixel0_y_i;
    logic signed [15:0] pixel1_x_i;
    logic signed [15:0] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic x_major_o;
    logic signed [15:0] major_o;
    logic signed [15:0] minor_o;
    logic valid_o;
    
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
    int test_num = 0;
    
    // Task to apply reset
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
    
    // Task to start line drawing and wait for line_prep_state
    task start_line(input logic signed [15:0] x0, y0, x1, y1);
        // Set inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        
        // Assert draw_line
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        
        // Wait for line_prep_state (state 1) - we can observe busy_o
        // After draw_line, module should enter line_prep_state
        // We need to wait for the state transition
        @(posedge clk_i);
        #1;
        
        // Now in line_prep_state, wait for transition to line_state
        // The line_prep_state takes one clock cycle
        @(posedge clk_i);
        #1;
        
        // Now should be in line_state
    endtask
    
    // Task to check x_major selection
    task check_x_major(input logic signed [15:0] x0, y0, x1, y1, 
                       input string test_name);
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;
        
        test_num++;
        $display("Running test %0d: %s", test_num, test_name);
        
        // Calculate expected values
        xdiff = x1 - x0;
        ydiff = y1 - y0;
        if (xdiff < 0) xdiff = -xdiff;
        if (ydiff < 0) ydiff = -ydiff;
        
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;
        
        // Start line drawing
        start_line(x0, y0, x1, y1);
        
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: x_major_o = %0d, expected %0d", 
                   test_name, x_major_o, expected_x_major); end
        end
        
        // Check busy_o is high (still processing)
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: busy_o = %0d, expected 1", 
                   test_name, busy_o); end
        end
        
        // Check valid_o is low during line_state
        if (valid_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: valid_o = %0d, expected 0", 
                   test_name, valid_o); end
        end
        
        $display("  x_major_o = %0d (expected %0d) - PASS", x_major_o, expected_x_major);
    endtask
    
    // Task to check y_major selection
    task check_y_major(input logic signed [15:0] x0, y0, x1, y1,
                       input string test_name);
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;
        
        test_num++;
        $display("Running test %0d: %s", test_num, test_name);
        
        // Calculate expected values
        xdiff = x1 - x0;
        ydiff = y1 - y0;
        if (xdiff < 0) xdiff = -xdiff;
        if (ydiff < 0) ydiff = -ydiff;
        
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;
        
        // Start line drawing
        start_line(x0, y0, x1, y1);
        
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: x_major_o = %0d, expected %0d", 
                   test_name, x_major_o, expected_x_major); end
        end
        
        // Check busy_o is high (still processing)
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: busy_o = %0d, expected 1", 
                   test_name, busy_o); end
        end
        
        // Check valid_o is low during line_state
        if (valid_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: valid_o = %0d, expected 0", 
                   test_name, valid_o); end
        end
        
        $display("  x_major_o = %0d (expected %0d) - PASS", x_major_o, expected_x_major);
    endtask
    
    // Task to check equal axis deltas
    task check_equal_axis(input logic signed [15:0] x0, y0, x1, y1,
                          input string test_name);
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;
        
        test_num++;
        $display("Running test %0d: %s", test_num, test_name);
        
        // Calculate expected values
        xdiff = x1 - x0;
        ydiff = y1 - y0;
        if (xdiff < 0) xdiff = -xdiff;
        if (ydiff < 0) ydiff = -ydiff;
        
        // For equal deltas, spec says Y is major (x_major_o = 0)
        expected_x_major = 1'b0;
        
        // Start line drawing
        start_line(x0, y0, x1, y1);
        
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: x_major_o = %0d, expected %0d", 
                   test_name, x_major_o, expected_x_major); end
        end
        
        // Check busy_o is high (still processing)
        if (busy_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: busy_o = %0d, expected 1", 
                   test_name, busy_o); end
        end
        
        // Check valid_o is low during line_state
        if (valid_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] %s: valid_o = %0d, expected 0", 
                   test_name, valid_o); end
        end
        
        $display("  x_major_o = %0d (expected %0d) - PASS", x_major_o, expected_x_major);
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize signals
        clk_i = 0;
        rst_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        
        // Generate clock
        forever begin
            #5 clk_i = ~clk_i;
        end
    end
    
    // Test sequence
    initial begin
        // Wait for clock to start
        #10;
        
        // Apply reset
        apply_reset();
        
        // Test 1: x_major_selected - horizontal line (x diff > y diff)
        check_x_major(0, 0, 100, 10, "x_major_selected_horizontal");
        
        // Test 2: x_major_selected - steep x line
        check_x_major(-50, 20, 50, 30, "x_major_selected_steep_x");
        
        // Test 3: x_major_selected - negative slope
        check_x_major(10, 50, 110, 40, "x_major_selected_negative_slope");
        
        // Test 4: y_major_selected - vertical line (y diff > x diff)
        check_y_major(0, 0, 10, 100, "y_major_selected_vertical");
        
        // Test 5: y_major_selected - steep y line
        check_y_major(-20, -50, 30, 50, "y_major_selected_steep_y");
        
        // Test 6: y_major_selected - negative slope
        check_y_major(50, 10, 40, 110, "y_major_selected_negative_slope");
        
        // Test 7: equal_axis_deltas - 45 degree line
        check_equal_axis(0, 0, 100, 100, "equal_axis_deltas_45deg");
        
        // Test 8: equal_axis_deltas - negative 45 degree line
        check_equal_axis(0, 100, 100, 0, "equal_axis_deltas_neg_45deg");
        
        // Test 9: equal_axis_deltas - zero length line
        check_equal_axis(50, 50, 50, 50, "equal_axis_deltas_zero_length");
        
        // Test 10: x_major_selected - large coordinates
        check_x_major(-32768, -32768, 32767, 0, "x_major_selected_large_coords");
        
        // Test 11: y_major_selected - large coordinates
        check_y_major(-32768, -32768, 0, 32767, "y_major_selected_large_coords");
        
        // Test 12: x_major_selected - single pixel difference
        check_x_major(5, 5, 6, 5, "x_major_selected_single_pixel");
        
        // Test 13: y_major_selected - single pixel difference
        check_y_major(5, 5, 5, 6, "y_major_selected_single_pixel");
        
        // Test 14: equal_axis_deltas - single pixel diagonal
        check_equal_axis(5, 5, 6, 6, "equal_axis_deltas_single_diag");
        
        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_LINE_STATE_INIT =====
module tb_REQ_LINE_STATE_INIT;
    reg __req_done = 1'b0;
    // DUT interface parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // Testbench local parameters
    localparam int_width = point_width;
    localparam frac_width = subpixel_width;
    localparam total_width = point_width + subpixel_width;
    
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
    initial begin
        clk_i = 0;
        forever #5 clk_i = ~clk_i;
    end
    
    // Test control
    int test_num = 0;
    
    // Task to apply reset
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
    
    // Task to wait for line_prep_state to complete and enter line_state
    task wait_for_line_state();
        // Wait for busy to go high (line_prep_state)
        wait(busy_o === 1);
        // Wait one more clock for line_state
        @(posedge clk_i);
        #1;
    endtask
    
    // Task to check line_state initialization
    task check_line_state_init(
        input logic expected_x_major,
        input logic signed [point_width-1:0] expected_major,
        input logic signed [point_width-1:0] expected_minor,
        input logic expected_valid,
        input string scenario_name
    );
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_x_major, x_major_o); end
        end
        
        // Check major_o
        if (major_o !== expected_major) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_major, major_o); end
        end
        
        // Check minor_o
        if (minor_o !== expected_minor) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_minor, minor_o); end
        end
        
        // Check busy_o
        if (busy_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high in line_state", scenario_name); end
        end
        
        // Check valid_o
        if (valid_o !== expected_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_valid, valid_o); end
        end
        
        // Check state transition to raster_state (busy should remain high)
        @(posedge clk_i);
        #1;
        if (busy_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: Should transition to raster_state (busy_o should remain high)", scenario_name); end
        end
    endtask
    
    // Task to run a test scenario
    task run_scenario(
        input logic signed [point_width-1:-subpixel_width] x0,
        input logic signed [point_width-1:-subpixel_width] y0,
        input logic signed [point_width-1:-subpixel_width] x1,
        input logic signed [point_width-1:-subpixel_width] y1,
        input logic expected_x_major,
        input logic signed [point_width-1:0] expected_major,
        input logic signed [point_width-1:0] expected_minor,
        input logic expected_valid,
        input string scenario_name
    );
        test_num++;
        $display("Running scenario %0d: %s", test_num, scenario_name);
        
        apply_reset();
        
        // Set inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        
        // Start line drawing
        @(posedge clk_i);
        #1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        
        // Wait for line_state
        wait_for_line_state();
        
        // Check initialization
        check_line_state_init(expected_x_major, expected_major, expected_minor, expected_valid, scenario_name);
        
        // Wait for line to complete (busy goes low)
        wait(busy_o === 0);
        @(posedge clk_i);
        #1;
    endtask
    
    // Helper function to extract integer part from fixed-point
    function automatic logic signed [point_width-1:0] get_int_part(
        input logic signed [point_width-1:-subpixel_width] value
    );
        logic signed [point_width-1:0] int_part;
        int_part = value[point_width-1:-subpixel_width] >>> subpixel_width;
        return int_part;
    endfunction
    
    // Main test sequence
    initial begin
        // Test 1: x_major_init, left_inside
        // Line from (1.5, 2.5) to (5.5, 4.5) - x major, left point inside
        run_scenario(
            32'sh00018000,  // 1.5
            32'sh00028000,  // 2.5
            32'sh00058000,  // 5.5
            32'sh00048000,  // 4.5
            1,              // x_major
            16'sd1,         // major = int(1.5) = 1
            16'sd2,         // minor = int(2.5) = 2
            1,              // valid (inside screen)
            "x_major_init_left_inside"
        );
        
        // Test 2: x_major_init, left_outside
        // Line from (-3.5, 2.5) to (5.5, 4.5) - x major, left point outside
        run_scenario(
            -32'sh00038000, // -3.5
            32'sh00028000,  // 2.5
            32'sh00058000,  // 5.5
            32'sh00048000,  // 4.5
            1,              // x_major
            -16'sd3,        // major = int(-3.5) = -3
            16'sd2,         // minor = int(2.5) = 2
            0,              // invalid (outside screen)
            "x_major_init_left_outside"
        );
        
        // Test 3: y_major_init, left_inside
        // Line from (2.5, 1.5) to (4.5, 5.5) - y major, left point inside
        run_scenario(
            32'sh00028000,  // 2.5
            32'sh00018000,  // 1.5
            32'sh00048000,  // 4.5
            32'sh00058000,  // 5.5
            0,              // y_major
            16'sd1,         // major = int(1.5) = 1
            16'sd2,         // minor = int(2.5) = 2
            1,              // valid (inside screen)
            "y_major_init_left_inside"
        );
        
        // Test 4: y_major_init, left_outside
        // Line from (2.5, -3.5) to (4.5, 5.5) - y major, left point outside
        run_scenario(
            32'sh00028000,  // 2.5
            -32'sh00038000, // -3.5
            32'sh00048000,  // 4.5
            32'sh00058000,  // 5.5
            0,              // y_major
            -16'sd3,        // major = int(-3.5) = -3
            16'sd2,         // minor = int(2.5) = 2
            0,              // invalid (outside screen)
            "y_major_init_left_outside"
        );
        
        // Test 5: Edge case - x_major with negative coordinates, left inside
        // Line from (-2.5, -1.5) to (3.5, 2.5) - x major, left point inside
        run_scenario(
            -32'sh00028000, // -2.5
            -32'sh00018000, // -1.5
            32'sh00038000,  // 3.5
            32'sh00028000,  // 2.5
            1,              // x_major
            -16'sd2,        // major = int(-2.5) = -2
            -16'sd1,        // minor = int(-1.5) = -1
            1,              // valid (inside screen)
            "x_major_negative_left_inside"
        );
        
        // Test 6: Edge case - y_major with negative coordinates, left outside
        // Line from (-1.5, -4.5) to (2.5, 3.5) - y major, left point outside
        run_scenario(
            -32'sh00018000, // -1.5
            -32'sh00048000, // -4.5
            32'sh00028000,  // 2.5
            32'sh00038000,  // 3.5
            0,              // y_major
            -16'sd4,        // major = int(-4.5) = -4
            -16'sd1,        // minor = int(-1.5) = -1
            0,              // invalid (outside screen)
            "y_major_negative_left_outside"
        );
        
        // Test 7: Exact integer coordinates - x_major, left inside
        // Line from (2, 3) to (7, 5) - x major, left point inside
        run_scenario(
            32'sh00020000,  // 2.0
            32'sh00030000,  // 3.0
            32'sh00070000,  // 7.0
            32'sh00050000,  // 5.0
            1,              // x_major
            16'sd2,         // major = int(2.0) = 2
            16'sd3,         // minor = int(3.0) = 3
            1,              // valid (inside screen)
            "x_major_integer_left_inside"
        );
        
        // Test 8: Exact integer coordinates - y_major, left outside
        // Line from (3, -2) to (5, 6) - y major, left point outside
        run_scenario(
            32'sh00030000,  // 3.0
            -32'sh00020000, // -2.0
            32'sh00050000,  // 5.0
            32'sh00060000,  // 6.0
            0,              // y_major
            -16'sd2,        // major = int(-2.0) = -2
            16'sd3,         // minor = int(3.0) = 3
            0,              // invalid (outside screen)
            "y_major_integer_left_outside"
        );
        
        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_NEG_SLOPE =====
module tb_REQ_RASTER_STEP_NEG_SLOPE;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: valid_o mismatch. Expected %0d, got %0d", scenario, exp_valid, valid_o); end
            end
            if (exp_valid) begin
                if (major_o !== exp_major) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: major_o mismatch. Expected %0d, got %0d", scenario, exp_major, major_o); end
                end
                if (minor_o !== exp_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: minor_o mismatch. Expected %0d, got %0d", scenario, exp_minor, minor_o); end
                end
            end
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
            
            // Wait for line_prep and line_state
            repeat (3) @(posedge clk_i);
            #1;
            
            // Check x_major_o is 0 (y-major)
            if (x_major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: x_major_o should be 0 for y-major line"); end
            end
            
            // First pixel should be (0, 10)
            check_pixel(10, 0, 1, "neg_slope_y_major first pixel");
            
            // Read pixels and verify
            // Expected sequence for y-major negative slope:
            // (10,0), (9,0), (9,1), (8,1), (8,2), (7,2), (7,3), (6,3), (6,4), (5,4), (5,5)
            // But we need to check the rasterization steps
            // After first pixel, read next pixels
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
            
            // Wait for line_prep and line_state
            repeat (3) @(posedge clk_i);
            #1;
            
            // Check x_major_o is 1 (x-major)
            if (x_major_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: x_major_o should be 1 for x-major line"); end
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
            
            // Wait for line_prep and line_state
            repeat (3) @(posedge clk_i);
            #1;
            
            // Check x_major_o is 1 (x-major)
            if (x_major_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: x_major_o should be 1 for x-major line"); end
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
            
            // Wait for line_prep and line_state
            repeat (3) @(posedge clk_i);
            #1;
            
            // Check x_major_o is 1 (x-major)
            if (x_major_o !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: x_major_o should be 1 for x-major line"); end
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
    
    // Test control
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
            @(posedge clk_i);
            #1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to wait for busy to deassert
    task wait_for_busy_deassert;
        begin
            // Wait for busy to be asserted first
            wait(busy_o == 1);
            // Then wait for it to deassert
            wait(busy_o == 0);
            #1;
        end
    endtask
    
    // Test scenario: line_complete
    // Verify that when major coordinate reaches goal, busy deasserts and valid clears
    task test_line_complete;
        begin
            $display("  Testing line_complete scenario...");
            
            // Reset DUT
            reset_dut();
            
            // Start a simple horizontal line from (0,0) to (5,0)
            start_line(0, 0, 5, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                @(posedge clk_i);
                #1;
            end
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion"); end
            
            // Check that valid is cleared
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after line completion"); end
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 5)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for horizontal line, got %0d", major_o); end
            end else begin
                if (major_o !== 0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 0 (goal) for vertical line, got %0d", major_o); end
            end
            
            $display("  line_complete scenario passed");
        end
    endtask
    
    // Test scenario: line_complete_no_read
    // Verify that line completes even without reading all pixels
    task test_line_complete_no_read;
        begin
            $display("  Testing line_complete_no_read scenario...");
            
            // Reset DUT
            reset_dut();
            
            // Start a simple vertical line from (0,0) to (0,5)
            start_line(0, 0, 0, 5);
            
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
            
            // Wait for busy to deassert (line should complete internally)
            wait_for_busy_deassert();
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion without reading"); end
            
            // Check that valid is cleared
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after line completion without reading"); end
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 0 (goal) for vertical line, got %0d", major_o); end
            end else begin
                if (major_o !== 5)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for horizontal line, got %0d", major_o); end
            end
            
            $display("  line_complete_no_read scenario passed");
        end
    endtask
    
    // Test diagonal line completion
    task test_diagonal_line;
        begin
            $display("  Testing diagonal line completion...");
            
            // Reset DUT
            reset_dut();
            
            // Start a diagonal line from (0,0) to (5,5)
            start_line(0, 0, 5, 5);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                @(posedge clk_i);
                #1;
            end
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after diagonal line completion"); end
            
            // Check that valid is cleared
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after diagonal line completion"); end
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 5)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for diagonal line, got %0d", major_o); end
            end else begin
                if (major_o !== 5)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for diagonal line, got %0d", major_o); end
            end
            
            $display("  diagonal line completion passed");
        end
    endtask
    
    // Test negative slope line completion
    task test_negative_slope;
        begin
            $display("  Testing negative slope line completion...");
            
            // Reset DUT
            reset_dut();
            
            // Start a line with negative slope from (0,5) to (5,0)
            start_line(0, 5, 5, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                @(posedge clk_i);
                #1;
            end
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after negative slope line completion"); end
            
            // Check that valid is cleared
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after negative slope line completion"); end
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 5)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for negative slope line, got %0d", major_o); end
            end else begin
                if (major_o !== 0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 0 (goal) for negative slope line, got %0d", major_o); end
            end
            
            $display("  negative slope line completion passed");
        end
    endtask
    
    // Test single pixel line
    task test_single_pixel;
        begin
            $display("  Testing single pixel line completion...");
            
            // Reset DUT
            reset_dut();
            
            // Start a single pixel line from (3,3) to (3,3)
            start_line(3, 3, 3, 3);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read the single pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            
            // Wait for busy to deassert
            wait_for_busy_deassert();
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after single pixel line completion"); end
            
            // Check that valid is cleared
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after single pixel line completion"); end
            
            $display("  single pixel line completion passed");
        end
    endtask
    
    // Main test flow
    initial begin
        test_count = 0;
        
        $display("Starting REQ_RASTER_DONE tests...");
        
        // Test line_complete scenario
        test_line_complete();
        test_count = test_count + 1;
        
        // Test line_complete_no_read scenario
        test_line_complete_no_read();
        test_count = test_count + 1;
        
        // Additional edge case tests
        test_diagonal_line();
        test_count = test_count + 1;
        
        test_negative_slope();
        test_count = test_count + 1;
        
        test_single_pixel();
        test_count = test_count + 1;
        
        $display("PASS: [REQ_RASTER_DONE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
