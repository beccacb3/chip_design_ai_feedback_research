`timescale 1ns/1ps

module tb_bresenham_line;

parameter point_width = 16;
parameter subpixel_width = 16;
parameter CLK_PERIOD = 10;
parameter MAX_POINTS = 10;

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
logic valid_o;
logic signed [point_width-1:0] major_o;
logic signed [point_width-1:0] minor_o;
logic x_major_o;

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
initial begin
    clk_i = 0;
    forever #(CLK_PERIOD/2) clk_i = ~clk_i;
end

// Testbench control
int test_count = 0;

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

// Task to wait for DUT to become ready
task wait_ready();
    while (busy_o) begin
        @(posedge clk_i);
        #1;
    end
endtask

// Task to start line drawing
task start_line(input signed [point_width-1:-subpixel_width] x0,
                input signed [point_width-1:-subpixel_width] y0,
                input signed [point_width-1:-subpixel_width] x1,
                input signed [point_width-1:-subpixel_width] y1);
    wait_ready();
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = 1;
    @(posedge clk_i);
    #1;
    draw_line_i = 0;
endtask

// Task to read next pixel
task read_next_pixel(output logic signed [point_width-1:0] major,
                     output logic signed [point_width-1:0] minor,
                     output logic valid);
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    major = major_o;
    minor = minor_o;
    valid = valid_o;
endtask

// Task to check reset state
task check_reset_state();
    if (busy_o !== 0) $fatal(1, "FAIL: busy_o not 0 after reset");
    if (valid_o !== 0) $fatal(1, "FAIL: valid_o not 0 after reset");
    if (x_major_o !== 0) $fatal(1, "FAIL: x_major_o not 0 after reset");
    if (major_o !== 0) $fatal(1, "FAIL: major_o not 0 after reset");
    if (minor_o !== 0) $fatal(1, "FAIL: minor_o not 0 after reset");
endtask

// Task to verify a line drawing
task verify_line(input signed [point_width-1:-subpixel_width] x0,
                 input signed [point_width-1:-subpixel_width] y0,
                 input signed [point_width-1:-subpixel_width] x1,
                 input signed [point_width-1:-subpixel_width] y1,
                 input int expected_major[0:MAX_POINTS-1],
                 input int expected_minor[0:MAX_POINTS-1],
                 input int num_points,
                 input int expected_x_major);
    
    logic signed [point_width-1:0] major, minor;
    logic valid;
    int i;
    
    // Start line drawing
    start_line(x0, y0, x1, y1);
    
    // Check busy signal
    if (!busy_o) $fatal(1, "FAIL: busy_o not set after draw_line_i");
    
    // Check x_major_o
    if (x_major_o !== expected_x_major) 
        $fatal(1, "FAIL: x_major_o mismatch. Expected %0d, got %0d", expected_x_major, x_major_o);
    
    // Read all expected points
    for (i = 0; i < num_points; i++) begin
        read_next_pixel(major, minor, valid);
        if (!valid) $fatal(1, "FAIL: valid_o not set for point %0d", i);
        if (major !== expected_major[i]) 
            $fatal(1, "FAIL: major mismatch at point %0d. Expected %0d, got %0d", 
                   i, expected_major[i], major);
        if (minor !== expected_minor[i]) 
            $fatal(1, "FAIL: minor mismatch at point %0d. Expected %0d, got %0d", 
                   i, expected_minor[i], minor);
    end
    
    // Check that no more points are valid
    read_next_pixel(major, minor, valid);
    if (valid) $fatal(1, "FAIL: valid_o still set after all points read");
    
    // Check busy goes low after line complete
    wait_ready();
    if (busy_o) $fatal(1, "FAIL: busy_o not cleared after line complete");
    
    test_count++;
endtask

// Test 1: Horizontal line (x-major)
task test_horizontal_line();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 0;
    exp_major[2] = 2; exp_minor[2] = 0;
    exp_major[3] = 3; exp_minor[3] = 0;
    exp_major[4] = 4; exp_minor[4] = 0;
    
    verify_line(0, 0, 4, 0, exp_major, exp_minor, 5, 1);
    $display("Test 1 (horizontal line) passed");
endtask

// Test 2: Vertical line (y-major)
task test_vertical_line();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 0; exp_minor[1] = 1;
    exp_major[2] = 0; exp_minor[2] = 2;
    exp_major[3] = 0; exp_minor[3] = 3;
    exp_major[4] = 0; exp_minor[4] = 4;
    
    verify_line(0, 0, 0, 4, exp_major, exp_minor, 5, 0);
    $display("Test 2 (vertical line) passed");
endtask

// Test 3: Diagonal line (45 degrees, x-major)
task test_diagonal_line();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 1;
    exp_major[2] = 2; exp_minor[2] = 2;
    exp_major[3] = 3; exp_minor[3] = 3;
    exp_major[4] = 4; exp_minor[4] = 4;
    
    verify_line(0, 0, 4, 4, exp_major, exp_minor, 5, 1);
    $display("Test 3 (diagonal line) passed");
endtask

// Test 4: Line with positive slope (x-major)
task test_positive_slope();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 1;
    exp_major[2] = 2; exp_minor[2] = 2;
    exp_major[3] = 3; exp_minor[3] = 2;
    exp_major[4] = 4; exp_minor[4] = 3;
    
    verify_line(0, 0, 4, 3, exp_major, exp_minor, 5, 1);
    $display("Test 4 (positive slope) passed");
endtask

// Test 5: Line with negative slope (x-major)
task test_negative_slope();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 3;
    exp_major[1] = 1; exp_minor[1] = 2;
    exp_major[2] = 2; exp_minor[2] = 2;
    exp_major[3] = 3; exp_minor[3] = 1;
    exp_major[4] = 4; exp_minor[4] = 0;
    
    verify_line(0, 3, 4, 0, exp_major, exp_minor, 5, 1);
    $display("Test 5 (negative slope) passed");
endtask

// Test 6: Line with positive slope (y-major)
task test_positive_slope_y_major();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 0; exp_minor[1] = 1;
    exp_major[2] = 1; exp_minor[2] = 2;
    exp_major[3] = 1; exp_minor[3] = 3;
    exp_major[4] = 2; exp_minor[4] = 4;
    
    verify_line(0, 0, 2, 4, exp_major, exp_minor, 5, 0);
    $display("Test 6 (positive slope y-major) passed");
endtask

// Test 7: Line with negative slope (y-major)
task test_negative_slope_y_major();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 2; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 1;
    exp_major[2] = 1; exp_minor[2] = 2;
    exp_major[3] = 0; exp_minor[3] = 3;
    exp_major[4] = 0; exp_minor[4] = 4;
    
    verify_line(2, 0, 0, 4, exp_major, exp_minor, 5, 0);
    $display("Test 7 (negative slope y-major) passed");
endtask

// Test 8: Single point line
task test_single_point();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 5; exp_minor[0] = 5;
    
    verify_line(5, 5, 5, 5, exp_major, exp_minor, 1, 1);
    $display("Test 8 (single point) passed");
endtask

// Test 9: Line with subpixel coordinates
task test_subpixel_coordinates();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 0;
    exp_major[2] = 2; exp_minor[2] = 1;
    exp_major[3] = 3; exp_minor[3] = 1;
    exp_major[4] = 4; exp_minor[4] = 2;
    
    // Use subpixel coordinates (0.5, 0.5) to (4.5, 2.5)
    x0 = 32'h00008000; // 0.5
    y0 = 32'h00008000; // 0.5
    x1 = 32'h00048000; // 4.5
    y1 = 32'h00028000; // 2.5
    
    verify_line(x0, y0, x1, y1, exp_major, exp_minor, 5, 1);
    $display("Test 9 (subpixel coordinates) passed");
endtask

// Test 10: Negative coordinates
task test_negative_coordinates();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = -4; exp_minor[0] = -2;
    exp_major[1] = -3; exp_minor[1] = -1;
    exp_major[2] = -2; exp_minor[2] = -1;
    exp_major[3] = -1; exp_minor[3] = 0;
    exp_major[4] = 0;  exp_minor[4] = 0;
    
    verify_line(-4, -2, 0, 0, exp_major, exp_minor, 5, 1);
    $display("Test 10 (negative coordinates) passed");
endtask

// Test 11: Steep line (y-major, slope > 1)
task test_steep_line();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 0; exp_minor[1] = 1;
    exp_major[2] = 1; exp_minor[2] = 2;
    exp_major[3] = 1; exp_minor[3] = 3;
    exp_major[4] = 2; exp_minor[4] = 4;
    exp_major[5] = 2; exp_minor[5] = 5;
    
    verify_line(0, 0, 2, 5, exp_major, exp_minor, 6, 0);
    $display("Test 11 (steep line) passed");
endtask

// Test 12: Shallow line (x-major, slope < 0.5)
task test_shallow_line();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 0;
    exp_major[2] = 2; exp_minor[2] = 1;
    exp_major[3] = 3; exp_minor[3] = 1;
    exp_major[4] = 4; exp_minor[4] = 1;
    exp_major[5] = 5; exp_minor[5] = 2;
    
    verify_line(0, 0, 5, 2, exp_major, exp_minor, 6, 1);
    $display("Test 12 (shallow line) passed");
endtask

// Test 13: Reverse direction line (right to left)
task test_reverse_direction();
    int exp_major[0:MAX_POINTS-1];
    int exp_minor[0:MAX_POINTS-1];
    
    exp_major[0] = 0; exp_minor[0] = 0;
    exp_major[1] = 1; exp_minor[1] = 0;
    exp_major[2] = 2; exp_minor[2] = 0;
    exp_major[3] = 3; exp_minor[3] = 0;
    exp_major[4] = 4; exp_minor[4] = 0;
    
    verify_line(4, 0, 0, 0, exp_major, exp_minor, 5, 1);
    $display("Test 13 (reverse direction) passed");
endtask

// Test 14: Busy signal behavior
task test_busy_signal();
    logic signed [point_width-1:0] major, minor;
    logic valid;
    int i;
    
    // Start a line
    start_line(0, 0, 4, 0);
    
    // Try to start another line while busy
    draw_line_i = 1;
    @(posedge clk_i);
    #1;
    draw_line_i = 0;
    
    // Read all points
    for (i = 0; i < 5; i++) begin
        read_next_pixel(major, minor, valid);
    end
    
    // Check busy goes low
    wait_ready();
    if (busy_o) $fatal(1, "FAIL: busy_o not cleared");
    
    $display("Test 14 (busy signal) passed");
endtask

// Test 15: Read pixel without starting line
task test_read_without_line();
    logic signed [point_width-1:0] major, minor;
    logic valid;
    
    reset_dut();
    read_next_pixel(major, minor, valid);
    if (valid) $fatal(1, "FAIL: valid_o set without line drawing");
    
    $display("Test 15 (read without line) passed");
endtask

// Main test sequence
initial begin
    $display("Starting Bresenham line testbench...");
    
    // Reset and check initial state
    reset_dut();
    check_reset_state();
    
    // Run all tests
    test_horizontal_line();
    test_vertical_line();
    test_diagonal_line();
    test_positive_slope();
    test_negative_slope();
    test_positive_slope_y_major();
    test_negative_slope_y_major();
    test_single_point();
    test_subpixel_coordinates();
    test_negative_coordinates();
    test_steep_line();
    test_shallow_line();
    test_reverse_direction();
    test_busy_signal();
    test_read_without_line();
    
    // Summary
    $display("ALL TESTS PASSED");
    $display("Total tests run: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
