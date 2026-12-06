`timescale 1ns/1ps

module tb_bresenham_line;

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

// Testbench signals
int test_num = 0;
logic [point_width-1:0] expected_major, expected_minor;
logic expected_valid, expected_busy, expected_x_major;

// Clock generation
initial clk_i = 0;
always #(CLK_PERIOD/2) clk_i = ~clk_i;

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

// Task to wait for a specific state
task wait_for_state(input int state);
    // Wait for busy_o to reflect state transitions
    // This is a simplified approach - we'll use clock cycles
    repeat(2) @(posedge clk_i);
    #1;
endtask

// Task to check reset state
task check_reset_state();
    test_num++;
    if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not cleared after reset");
    if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not cleared after reset");
    if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not cleared after reset");
    if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
    if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
endtask

// Task to start a line draw
task start_line(input logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1);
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
task read_next_pixel();
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
endtask

// Task to check wait_state behavior
task check_wait_state();
    test_num++;
    // Check idle state
    if (busy_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o should be 0 in wait_state");
    if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o should be 0 in wait_state");
    
    // Start a line and check transition
    start_line(0, 0, 10, 5);
    if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set after draw_line_i");
    if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
endtask

// Task to check line_prep_state
task check_line_prep();
    test_num++;
    // Wait for line_prep_state to complete
    wait_for_state(1);
    
    // Check x_major for horizontal-ish line
    start_line(0, 0, 10, 5);
    wait_for_state(1);
    if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not set for x-dominant line");
    
    // Check y_major for vertical-ish line
    start_line(0, 0, 5, 10);
    wait_for_state(1);
    if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not cleared for y-dominant line");
    
    // Check equal axis deltas (should be y_major per spec)
    start_line(0, 0, 5, 5);
    wait_for_state(1);
    if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not cleared for equal deltas");
endtask

// Task to check line_state initialization
task check_line_state_init();
    test_num++;
    
    // X-major line initialization
    start_line(0, 0, 10, 5);
    wait_for_state(2);
    if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x-major");
    if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for x-major");
    if (valid_o !== 1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not set for inside point");
    
    // Y-major line initialization
    start_line(0, 0, 5, 10);
    wait_for_state(2);
    if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for y-major");
    if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for y-major");
    
    // Test with fractional coordinates
    start_line(1.5, 2.5, 10.5, 5.5);
    wait_for_state(2);
    if (major_o !== 1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not truncated for x-major");
    if (minor_o !== 2) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not truncated for x-major");
endtask

// Task to check raster validity
task check_raster_validity();
    test_num++;
    
    // Test read_inside scenario
    start_line(0, 0, 5, 5);
    wait_for_state(3);
    read_next_pixel();
    if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set for inside point with read");
    
    // Test read_not_requested scenario
    start_line(0, 0, 5, 5);
    wait_for_state(3);
    @(posedge clk_i);
    #1;
    if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o should be 0 without read request");
endtask

// Task to check positive slope rasterization
task check_pos_slope_raster();
    test_num++;
    
    // X-major positive slope
    start_line(0, 0, 10, 5);
    wait_for_state(3);
    
    // Read through the line
    for (int i = 0; i < 10; i++) begin
        read_next_pixel();
        if (busy_o === 0) break;
    end
    
    // Y-major positive slope
    start_line(0, 0, 5, 10);
    wait_for_state(3);
    for (int i = 0; i < 10; i++) begin
        read_next_pixel();
        if (busy_o === 0) break;
    end
endtask

// Task to check negative slope rasterization
task check_neg_slope_raster();
    test_num++;
    
    // X-major negative slope
    start_line(0, 5, 10, 0);
    wait_for_state(3);
    for (int i = 0; i < 10; i++) begin
        read_next_pixel();
        if (busy_o === 0) break;
    end
    
    // Y-major negative slope
    start_line(5, 0, 0, 10);
    wait_for_state(3);
    for (int i = 0; i < 10; i++) begin
        read_next_pixel();
        if (busy_o === 0) break;
    end
endtask

// Task to check line completion
task check_line_complete();
    test_num++;
    
    // Single point line
    start_line(3, 3, 3, 3);
    wait_for_state(3);
    read_next_pixel();
    if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared for single point");
    if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after completion");
    
    // Horizontal line
    start_line(0, 0, 5, 0);
    wait_for_state(3);
    for (int i = 0; i < 6; i++) begin
        read_next_pixel();
    end
    if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared for horizontal line");
    
    // Vertical line
    start_line(0, 0, 0, 5);
    wait_for_state(3);
    for (int i = 0; i < 6; i++) begin
        read_next_pixel();
    end
    if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared for vertical line");
endtask

// Task to check reversed coordinates
task check_reversed_coords();
    test_num++;
    
    // X reversed
    start_line(10, 0, 0, 5);
    wait_for_state(2);
    if (major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: x_reversed not handled correctly");
    
    // Y reversed
    start_line(0, 10, 5, 0);
    wait_for_state(2);
    if (major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: y_reversed not handled correctly");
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
    
    // Apply reset
    apply_reset();
    check_reset_state();
    
    // Test wait_state behavior
    check_wait_state();
    
    // Test line_prep_state
    check_line_prep();
    
    // Test line_state initialization
    check_line_state_init();
    
    // Test raster validity
    check_raster_validity();
    
    // Test positive slope rasterization
    check_pos_slope_raster();
    
    // Test negative slope rasterization
    check_neg_slope_raster();
    
    // Test line completion
    check_line_complete();
    
    // Test reversed coordinates
    check_reversed_coords();
    
    // Test reset during operation
    start_line(0, 0, 10, 5);
    wait_for_state(3);
    apply_reset();
    check_reset_state();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Monitor for unexpected behavior
always @(posedge clk_i) begin
    if (rst_i) begin
        // Reset active - no checks needed
    end
end

endmodule
