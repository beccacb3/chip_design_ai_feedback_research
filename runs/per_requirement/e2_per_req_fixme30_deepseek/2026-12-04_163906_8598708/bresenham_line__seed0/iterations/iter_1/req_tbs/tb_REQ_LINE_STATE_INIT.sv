`timescale 1ns/1ps

module tb_REQ_LINE_STATE_INIT;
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
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_x_major, x_major_o);
        end
        
        // Check major_o
        if (major_o !== expected_major) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_major, major_o);
        end
        
        // Check minor_o
        if (minor_o !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_minor, minor_o);
        end
        
        // Check busy_o
        if (busy_o !== 1) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high in line_state", scenario_name);
        end
        
        // Check valid_o
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %0d, got %0d", 
                   scenario_name, expected_valid, valid_o);
        end
        
        // Check state transition to raster_state (busy should remain high)
        @(posedge clk_i);
        #1;
        if (busy_o !== 1) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: Should transition to raster_state (busy_o should remain high)", scenario_name);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Testbench timeout");
    end

endmodule
