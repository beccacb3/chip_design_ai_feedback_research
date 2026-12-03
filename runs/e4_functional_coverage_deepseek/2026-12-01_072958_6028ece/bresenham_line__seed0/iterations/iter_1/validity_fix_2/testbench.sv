`timescale 1ns/1ps

module tb_bresenham_line;

parameter point_width = 16;
parameter subpixel_width = 16;
parameter CLK_PERIOD = 10;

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
always #(CLK_PERIOD/2) clk_i = ~clk_i;

// Testbench control
integer test_count = 0;

// Task to apply reset
task apply_reset();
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

// Task to check reset state
task check_reset_state();
begin
    if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not cleared after reset");
    if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not cleared after reset");
    if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not cleared after reset");
    if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
    if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
end
endtask

// Task to start line drawing and wait for line_prep_state
task start_line(input signed [point_width-1:-subpixel_width] x0, y0, x1, y1);
begin
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = 1;
    @(posedge clk_i);
    #1;
    draw_line_i = 0;
    // Wait for busy to be asserted (wait_state -> line_prep_state)
    while (!busy_o) begin
        @(posedge clk_i);
        #1;
    end
    // Wait one more clock for line_prep_state to complete
    @(posedge clk_i);
    #1;
end
endtask

// Task to wait for first valid pixel
task wait_for_first_valid();
begin
    while (!valid_o) begin
        @(posedge clk_i);
        #1;
    end
end
endtask

// Task to read pixel
task read_pixel();
begin
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
end
endtask

// Task to wait for not busy, reading pixels as needed
task wait_for_not_busy();
begin
    while (busy_o) begin
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    end
end
endtask

// Test 1: Reset behavior
task test_reset();
begin
    $display("Testing reset behavior...");
    apply_reset();
    check_reset_state();
    test_count = test_count + 1;
end
endtask

// Test 2: Wait state and draw start
task test_wait_state();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing wait state and draw start...");
    apply_reset();
    
    // Test horizontal line (x-major)
    x0 = 16'sd10 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd20 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = 1;
    @(posedge clk_i);
    #1;
    
    // Check busy is high
    if (!busy_o) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set after draw_line_i");
    // Check valid is cleared
    if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
    
    draw_line_i = 0;
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 3: Line preparation - x-major
task test_line_prep_x_major();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing line preparation - x-major...");
    apply_reset();
    
    // Horizontal line (x-major)
    x0 = 16'sd10 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd20 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Check x_major_o is set
    if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not set for horizontal line");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 4: Line preparation - y-major
task test_line_prep_y_major();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing line preparation - y-major...");
    apply_reset();
    
    // Vertical line (y-major)
    x0 = 16'sd5 <<< subpixel_width;
    y0 = 16'sd10 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd20 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Check x_major_o is not set
    if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for vertical line");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 5: Line preparation - equal deltas
task test_line_prep_equal();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing line preparation - equal deltas...");
    apply_reset();
    
    // Diagonal line (equal deltas)
    x0 = 16'sd10 <<< subpixel_width;
    y0 = 16'sd10 <<< subpixel_width;
    x1 = 16'sd20 <<< subpixel_width;
    y1 = 16'sd20 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Check x_major_o is not set (y-major for equal)
    if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for equal deltas");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 6: Line state initialization - x-major
task test_line_state_x_major();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing line state initialization - x-major...");
    apply_reset();
    
    // Horizontal line
    x0 = 16'sd10 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd20 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Wait for first valid pixel
    wait_for_first_valid();
    
    // Check initial coordinates
    if (major_o !== 16'sd10) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized to left_pixel_x");
    if (minor_o !== 16'sd5) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized to left_pixel_y");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 7: Line state initialization - y-major
task test_line_state_y_major();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing line state initialization - y-major...");
    apply_reset();
    
    // Vertical line
    x0 = 16'sd5 <<< subpixel_width;
    y0 = 16'sd10 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd20 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Wait for first valid pixel
    wait_for_first_valid();
    
    // Check initial coordinates
    if (major_o !== 16'sd10) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized to left_pixel_y");
    if (minor_o !== 16'sd5) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized to left_pixel_x");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 8: Raster step - positive slope x-major
task test_raster_pos_slope_x_major();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    integer expected_major, expected_minor;
    integer step_count;
    $display("Testing raster step - positive slope x-major...");
    apply_reset();
    
    // Line with positive slope
    x0 = 16'sd0 <<< subpixel_width;
    y0 = 16'sd0 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd3 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Read pixels and check progression
    expected_major = 0;
    expected_minor = 0;
    step_count = 0;
    
    while (busy_o) begin
        if (valid_o) begin
            if (major_o !== expected_major) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o mismatch at step %0d", step_count);
            if (minor_o !== expected_minor) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o mismatch at step %0d", step_count);
            step_count = step_count + 1;
            // Expected progression for line (0,0) to (5,3)
            if (step_count == 1) begin
                expected_major = 1;
                expected_minor = 0;
            end else if (step_count == 2) begin
                expected_major = 2;
                expected_minor = 1;
            end else if (step_count == 3) begin
                expected_major = 3;
                expected_minor = 1;
            end else if (step_count == 4) begin
                expected_major = 4;
                expected_minor = 2;
            end else if (step_count == 5) begin
                expected_major = 5;
                expected_minor = 3;
            end
        end
        read_pixel();
    end
    
    test_count = test_count + 1;
end
endtask

// Test 9: Raster step - positive slope y-major
task test_raster_pos_slope_y_major();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    integer expected_major, expected_minor;
    integer step_count;
    $display("Testing raster step - positive slope y-major...");
    apply_reset();
    
    // Line with positive slope, y-major
    x0 = 16'sd0 <<< subpixel_width;
    y0 = 16'sd0 <<< subpixel_width;
    x1 = 16'sd3 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Read pixels and check progression
    expected_major = 0;
    expected_minor = 0;
    step_count = 0;
    
    while (busy_o) begin
        if (valid_o) begin
            if (major_o !== expected_major) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o mismatch at step %0d", step_count);
            if (minor_o !== expected_minor) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o mismatch at step %0d", step_count);
            step_count = step_count + 1;
            // Expected progression for line (0,0) to (3,5)
            if (step_count == 1) begin
                expected_major = 1;
                expected_minor = 0;
            end else if (step_count == 2) begin
                expected_major = 2;
                expected_minor = 1;
            end else if (step_count == 3) begin
                expected_major = 3;
                expected_minor = 2;
            end else if (step_count == 4) begin
                expected_major = 4;
                expected_minor = 2;
            end else if (step_count == 5) begin
                expected_major = 5;
                expected_minor = 3;
            end
        end
        read_pixel();
    end
    
    test_count = test_count + 1;
end
endtask

// Test 10: Raster step - negative slope
task test_raster_neg_slope();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    integer expected_major, expected_minor;
    integer step_count;
    $display("Testing raster step - negative slope...");
    apply_reset();
    
    // Line with negative slope (x-major)
    x0 = 16'sd0 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd0 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Read pixels and check progression
    expected_major = 0;
    expected_minor = 5;
    step_count = 0;
    
    while (busy_o) begin
        if (valid_o) begin
            if (major_o !== expected_major) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o mismatch at step %0d", step_count);
            if (minor_o !== expected_minor) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: minor_o mismatch at step %0d", step_count);
            step_count = step_count + 1;
            // Expected progression for line (0,5) to (5,0)
            if (step_count == 1) begin
                expected_major = 1;
                expected_minor = 4;
            end else if (step_count == 2) begin
                expected_major = 2;
                expected_minor = 3;
            end else if (step_count == 3) begin
                expected_major = 3;
                expected_minor = 2;
            end else if (step_count == 4) begin
                expected_major = 4;
                expected_minor = 1;
            end else if (step_count == 5) begin
                expected_major = 5;
                expected_minor = 0;
            end
        end
        read_pixel();
    end
    
    test_count = test_count + 1;
end
endtask

// Test 11: Raster done
task test_raster_done();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing raster done...");
    apply_reset();
    
    // Single point line
    x0 = 16'sd5 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Wait for completion
    wait_for_not_busy();
    
    // Check busy is cleared
    if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared after line complete");
    // Check valid is cleared
    if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after line complete");
    
    test_count = test_count + 1;
end
endtask

// Test 12: Reversed coordinates
task test_reversed_coords();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing reversed coordinates...");
    apply_reset();
    
    // Reversed x coordinates
    x0 = 16'sd20 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd10 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Wait for first valid pixel
    wait_for_first_valid();
    
    // Check initial coordinates (should start from leftmost)
    if (major_o !== 16'sd10) $fatal(1, "[REQ_WAIT_STATE] FAIL: major_o not starting from leftmost point");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 13: Single point
task test_single_point();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing single point...");
    apply_reset();
    
    // Single point
    x0 = 16'sd5 <<< subpixel_width;
    y0 = 16'sd5 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd5 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Should have one valid pixel
    wait_for_first_valid();
    if (major_o !== 16'sd5) $fatal(1, "[REQ_WAIT_STATE] FAIL: major_o mismatch for single point");
    if (minor_o !== 16'sd5) $fatal(1, "[REQ_WAIT_STATE] FAIL: minor_o mismatch for single point");
    
    wait_for_not_busy();
    test_count = test_count + 1;
end
endtask

// Test 14: Read not requested
task test_read_not_requested();
begin
    reg signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
    $display("Testing read not requested...");
    apply_reset();
    
    // Horizontal line
    x0 = 16'sd0 <<< subpixel_width;
    y0 = 16'sd0 <<< subpixel_width;
    x1 = 16'sd5 <<< subpixel_width;
    y1 = 16'sd0 <<< subpixel_width;
    
    start_line(x0, y0, x1, y1);
    
    // Wait for completion without reading
    wait_for_not_busy();
    
    test_count = test_count + 1;
end
endtask

// Main test sequence
initial begin
    $display("Starting Bresenham line testbench...");
    
    // Run all tests
    test_reset();
    test_wait_state();
    test_line_prep_x_major();
    test_line_prep_y_major();
    test_line_prep_equal();
    test_line_state_x_major();
    test_line_state_y_major();
    test_raster_pos_slope_x_major();
    test_raster_pos_slope_y_major();
    test_raster_neg_slope();
    test_raster_done();
    test_reversed_coords();
    test_single_point();
    test_read_not_requested();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
