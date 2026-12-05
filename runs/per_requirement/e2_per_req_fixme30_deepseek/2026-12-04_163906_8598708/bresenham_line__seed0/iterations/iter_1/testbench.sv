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
    
    // Task to initialize all inputs
    task initialize_inputs;
        begin
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Test 1: Reset active - check outputs are cleared
    task test_reset_active;
        begin
            initialize_inputs();
            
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
            integer wait_count;
            
            // Start a line drawing operation
            rst_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 32'sd100;
            pixel1_y_i = 32'sd50;
            draw_line_i = 1;
            
            // Hold draw_line_i for multiple cycles
            @(posedge clk_i);
            @(posedge clk_i);
            @(posedge clk_i);
            draw_line_i = 0;
            
            // Wait for module to become busy with timeout
            wait_count = 0;
            while (busy_o !== 1'b1 && wait_count < 100) begin
                @(posedge clk_i);
                wait_count = wait_count + 1;
            end
            
            if (busy_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_during_operation - DUT never became busy"); end
            end
            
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
            integer wait_count;
            
            // Complete a line drawing operation
            rst_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 32'sd10;
            pixel1_y_i = 32'sd5;
            draw_line_i = 1;
            
            // Hold draw_line_i for multiple cycles
            @(posedge clk_i);
            @(posedge clk_i);
            @(posedge clk_i);
            draw_line_i = 0;
            
            // Wait for operation to complete with timeout
            wait_count = 0;
            while (busy_o !== 1'b0 && wait_count < 100) begin
                @(posedge clk_i);
                wait_count = wait_count + 1;
            end
            
            if (busy_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_after_operation - DUT never completed operation"); end
            end
            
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
        initialize_inputs();
        rst_i = 0;
        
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
        #100000;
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
    
    // Task to start line drawing and wait for line_prep_state completion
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
        
        // Wait for line_prep_state to complete (one clock cycle)
        // After this, module should be in line_state or raster_state
        @(posedge clk_i);
        #1;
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
    
    // Task to wait for line_state (after line_prep_state completes)
    task wait_for_line_state();
        // Wait for busy to go high (line_prep_state)
        wait(busy_o === 1);
        // Wait for valid_o to be asserted, indicating line_state has been entered
        // and the first pixel is ready
        wait(valid_o === 1 || valid_o === 0);
        // Wait one more clock to ensure we're in line_state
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
    
    // Test control
    int test_count;
    
    // Task to reset DUT
    task automatic reset_dut();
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
    
    // Task to start a line
    task automatic start_line(input signed [point_width-1:-subpixel_width] x0,
                   input signed [point_width-1:-subpixel_width] y0,
                   input signed [point_width-1:-subpixel_width] x1,
                   input signed [point_width-1:-subpixel_width] y1);
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
    endtask
    
    // Task to wait for raster state
    task automatic wait_for_raster();
        // Wait for busy to go high (line started)
        wait(busy_o == 1);
        // Wait through prep and line states (2 cycles)
        repeat(2) @(posedge clk_i);
        #1;
    endtask
    
    // Task to check valid_o behavior
    task automatic check_valid(input logic expected_valid, input string scenario);
        if (valid_o !== expected_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %s: valid_o = %b, expected %b", 
                   scenario, valid_o, expected_valid); end
        end
    endtask
    
    // Test 1: read_inside - read requested, point inside screen
    task automatic test_read_inside();
        string scenario = "read_inside";
        // Use a line that stays inside screen
        // Start at (0,0), end at (5,3) - all points inside
        start_line(0, 0, 5, 3);
        wait_for_raster();
        
        // First point should be valid (inside screen)
        check_valid(1, scenario);
        
        // Read next point - should be valid
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        check_valid(1, scenario);
        
        // Continue reading until line complete
        while (busy_o) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Points should be valid (inside screen)
            check_valid(1, scenario);
        end
    endtask
    
    // Test 2: read_outside - read requested, point outside screen
    task automatic test_read_outside();
        string scenario = "read_outside";
        // Use a line that goes outside screen
        // Start at (0,0), end at (20,10) - some points will be outside
        start_line(0, 0, 20, 10);
        wait_for_raster();
        
        // Read through all points
        while (busy_o) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            // Check if point is outside screen (major > 15 or major < 0)
            if (major_o > 15 || major_o < 0) begin
                check_valid(0, scenario);
            end else begin
                check_valid(1, scenario);
            end
        end
    endtask
    
    // Test 3: prev_outside - previous point was outside screen
    task automatic test_prev_outside();
        string scenario = "prev_outside";
        logic prev_was_outside;
        logic current_outside;
        // Use a line that goes outside then comes back inside
        // Start at (0,0), end at (20,0) - goes outside then comes back
        start_line(0, 0, 20, 0);
        wait_for_raster();
        
        // Read through all points
        prev_was_outside = 0;
        while (busy_o) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            
            // Check current point
            current_outside = (major_o > 15 || major_o < 0);
            
            // If previous was outside, valid should be 1 regardless of read
            if (prev_was_outside) begin
                check_valid(1, scenario);
            end else if (current_outside) begin
                check_valid(0, scenario);
            end else begin
                check_valid(1, scenario);
            end
            
            prev_was_outside = current_outside;
        end
    endtask
    
    // Test 4: prev_inside - previous point was inside screen
    task automatic test_prev_inside();
        string scenario = "prev_inside";
        // Use a line that stays inside screen
        start_line(0, 0, 5, 3);
        wait_for_raster();
        
        // First point should be valid
        check_valid(1, scenario);
        
        // Read next point without read - should be invalid
        @(posedge clk_i);
        #1;
        check_valid(0, scenario);
        
        // Read with read - should be valid
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        check_valid(1, scenario);
    endtask
    
    // Test 5: read_not_requested - no read requested
    task automatic test_read_not_requested();
        string scenario = "read_not_requested";
        // Use a line that stays inside screen
        start_line(0, 0, 5, 3);
        wait_for_raster();
        
        // First point should be valid
        check_valid(1, scenario);
        
        // Don't request read - next point should be invalid
        @(posedge clk_i);
        #1;
        check_valid(0, scenario);
        
        // Don't request read again - should still be invalid
        @(posedge clk_i);
        #1;
        check_valid(0, scenario);
        
        // Now request read - should be valid
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
        check_valid(1, scenario);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize
        reset_dut();
        
        // Run all tests
        test_read_inside();
        test_count++;
        $display("Test read_inside completed");
        
        reset_dut();
        test_read_outside();
        test_count++;
        $display("Test read_outside completed");
        
        reset_dut();
        test_prev_outside();
        test_count++;
        $display("Test prev_outside completed");
        
        reset_dut();
        test_prev_inside();
        test_count++;
        $display("Test prev_inside completed");
        
        reset_dut();
        test_read_not_requested();
        test_count++;
        $display("Test read_not_requested completed");
        
        // All tests passed
        $display("PASS: [REQ_RASTER_VALIDITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_POS_SLOPE =====
module tb_REQ_RASTER_STEP_POS_SLOPE;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] busy_o not set after draw_line_i"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] valid_o not set after read_pixel_i"); end
            end
        end
    endtask
    
    // Task to verify a line with positive slope
    task check_pos_slope_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        input integer expected_x_major;
        input integer expected_delta_major;
        input integer expected_delta_minor;
        input integer expected_major_goal;
        input integer expected_minor_goal;
        integer i;
        integer expected_major, expected_minor;
        integer eps;
        integer delta_major, delta_minor;
        integer major_goal, minor_goal;
        integer num_steps;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Line (%0d,%0d) to (%0d,%0d)", test_num, x0, y0, x1, y1);
            
            reset_dut();
            start_line(x0, y0, x1, y1);
            
            // Wait for first valid pixel (line_state)
            @(posedge clk_i);
            #1;
            if (!valid_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] No initial valid pixel"); end
            end
            
            // Check x_major_o
            if (x_major_o !== expected_x_major) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o mismatch: got %0d, expected %0d", x_major_o, expected_x_major); end
            end
            
            // Check first pixel
            if (major_o !== 0 || minor_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o); end
            end
            
            // Initialize expected values
            delta_major = expected_delta_major;
            delta_minor = expected_delta_minor;
            major_goal = expected_major_goal;
            minor_goal = expected_minor_goal;
            eps = 2 * delta_minor - delta_major;
            expected_major = 0;
            expected_minor = 0;
            num_steps = delta_major;
            
            // Read pixels until major reaches goal
            for (i = 0; i < num_steps; i++) begin
                read_next_pixel();
                
                // Check major increment
                expected_major = expected_major + 1;
                if (major_o !== expected_major) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major_o mismatch at step %0d: got %0d, expected %0d", i+1, major_o, expected_major); end
                end
                
                // Check minor based on eps
                if (eps >= delta_major) begin
                    expected_minor = expected_minor + 1;
                    eps = eps + 2 * delta_minor - 2 * delta_major;
                end else begin
                    eps = eps + 2 * delta_minor;
                end
                
                if (minor_o !== expected_minor) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor_o mismatch at step %0d: got %0d, expected %0d", i+1, minor_o, expected_minor); end
                end
            end
            
            // Check final pixel
            if (major_o !== major_goal || minor_o !== minor_goal) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (%0d,%0d)", major_o, minor_o, major_goal, minor_goal); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RASTER_STEP_POS_SLOPE tests");
        
        // Test 1: pos_slope_x_major - positive slope, x-major, with minor increments
        // Line from (0,0) to (5,3) - slope 0.6, x-major
        check_pos_slope_line(0, 0, 5, 3, 1, 5, 3, 5, 3);
        
        // Test 2: pos_slope_y_major - positive slope, y-major
        // Line from (0,0) to (3,5) - slope 1.67, y-major
        check_pos_slope_line(0, 0, 3, 5, 0, 5, 3, 5, 3);
        
        // Test 3: pos_slope_inc_minor - specifically test minor increment
        // Line from (0,0) to (4,3) - slope 0.75, x-major, multiple minor increments
        check_pos_slope_line(0, 0, 4, 3, 1, 4, 3, 4, 3);
        
        // Test 4: pos_slope_no_inc_minor - test when minor doesn't increment
        // Line from (0,0) to (4,1) - slope 0.25, x-major, only one minor increment
        check_pos_slope_line(0, 0, 4, 1, 1, 4, 1, 4, 1);
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Global timeout"); end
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
    
    // Task to wait for first valid pixel
    task wait_first_valid;
        begin
            // Wait for busy to be asserted
            while (!busy_o) begin
                @(posedge clk_i);
                #1;
            end
            // Wait for valid_o to be asserted (first pixel in raster_state)
            while (!valid_o) begin
                @(posedge clk_i);
                #1;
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
            
            // Wait for first valid pixel
            wait_first_valid();
            
            // Check x_major_o is 0 (y-major)
            if (x_major_o !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: x_major_o should be 0 for y-major line"); end
            end
            
            // First pixel should be (10, 0) - major=10, minor=0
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
            
            // Wait for first valid pixel
            wait_first_valid();
            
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
            
            // Wait for first valid pixel
            wait_first_valid();
            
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
    
    // Task to verify line completion
    task check_line_complete;
        input string scenario_name;
        begin
            // Check that busy is deasserted
            if (busy_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] %s: busy_o should be deasserted after line completion", scenario_name); end
            
            // Check that valid is cleared
            if (valid_o !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] %s: valid_o should be cleared after line completion", scenario_name); end
            
            $display("  %s passed", scenario_name);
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
            
            // Check completion conditions
            check_line_complete("line_complete");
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
            
            // Check completion conditions
            check_line_complete("line_complete_no_read");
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
            
            // Check completion conditions
            check_line_complete("diagonal_line");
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
            
            // Check completion conditions
            check_line_complete("negative_slope");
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
            
            // Check completion conditions
            check_line_complete("single_pixel");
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
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
