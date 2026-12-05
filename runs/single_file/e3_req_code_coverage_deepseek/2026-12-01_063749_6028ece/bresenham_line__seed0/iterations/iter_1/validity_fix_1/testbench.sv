`timescale 1ns/1ps

module tb_bresenham_line;

parameter point_width = 16;
parameter subpixel_width = 16;
parameter WAIT = 0, PREP = 1, INIT = 2, RASTER = 3;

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

// Test control
integer test_count = 0;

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

// Task: reset DUT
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

// Task: start line drawing
task start_line(input signed [point_width-1:-subpixel_width] x0,
                input signed [point_width-1:-subpixel_width] y0,
                input signed [point_width-1:-subpixel_width] x1,
                input signed [point_width-1:-subpixel_width] y1);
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

// Task: wait for DUT to enter raster_state
task wait_for_raster;
begin
    integer wait_count;
    wait_count = 0;
    // Wait for busy_o to be high (line_prep_state)
    while (!busy_o && wait_count < 20) begin
        @(posedge clk_i);
        #1;
        wait_count = wait_count + 1;
    end
    if (!busy_o) $fatal(1, "FAIL: DUT never became busy after draw_line_i");
    
    // Wait for raster_state - allow extra cycles for prep and init
    // The DUT should be in raster_state after 2-3 more cycles, but wait up to 10
    wait_count = 0;
    while (wait_count < 10) begin
        @(posedge clk_i);
        #1;
        wait_count = wait_count + 1;
        // Check if we're in raster_state by checking if major_o/minor_o are initialized
        // and busy is still high (not yet completed)
        if (busy_o && (major_o !== 0 || minor_o !== 0)) begin
            // Could be in raster_state - check if valid_o behavior is active
            // We'll just wait a couple more cycles to be safe
            if (wait_count >= 3) break;
        end
    end
end
endtask

// Task: check reset behavior
task check_reset;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Check outputs after reset
    if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset");
    if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset");
    if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not deasserted after reset");
    if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
    if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
    
    // Check reset release
    @(posedge clk_i);
    #1;
    if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset release");
    if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset release");
end
endtask

// Task: check wait state behavior
task check_wait_state;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Check idle in wait state
    if (busy_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o high in wait state");
    if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o high in wait state");
    
    // Start line drawing
    start_line(0, 0, 10, 5);
    
    // Check busy goes high
    if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set after draw_line_i");
    if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
end
endtask

// Task: check line prep state
task check_line_prep;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test x-major selection
    start_line(0, 0, 10, 5);
    @(posedge clk_i);
    #1;
    if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not set for x-major line");
    
    // Test y-major selection
    reset_dut();
    start_line(0, 0, 5, 10);
    @(posedge clk_i);
    #1;
    if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for y-major line");
    
    // Test equal deltas (should be y-major)
    reset_dut();
    start_line(0, 0, 5, 5);
    @(posedge clk_i);
    #1;
    if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for equal deltas");
end
endtask

// Task: check line state initialization
task check_line_state_init;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test x-major initialization
    start_line(0, 0, 10, 5);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x-major");
    if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for x-major");
    
    // Test y-major initialization
    reset_dut();
    start_line(0, 0, 5, 10);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for y-major");
    if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for y-major");
end
endtask

// Task: check raster validity
task check_raster_validity;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test read inside screen
    start_line(0, 0, 10, 5);
    wait_for_raster();
    
    // Assert read and wait for DUT to process
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set for inside screen");
    
    // Test read not requested
    @(posedge clk_i);
    #1;
    if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o set without read request");
end
endtask

// Task: check raster step positive slope
task check_raster_pos_slope;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test x-major positive slope
    start_line(0, 0, 10, 5);
    wait_for_raster();
    
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for x-major");
    
    // Test y-major positive slope
    reset_dut();
    start_line(0, 0, 5, 10);
    wait_for_raster();
    
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for y-major");
end
endtask

// Task: check raster step negative slope
task check_raster_neg_slope;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test y-major negative slope
    start_line(0, 10, 5, 0);
    wait_for_raster();
    
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 9) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not decremented for y-major");
    
    // Test x-major negative slope
    reset_dut();
    start_line(0, 10, 10, 0);
    wait_for_raster();
    
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not incremented for x-major");
end
endtask

// Task: check raster done
task check_raster_done;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test line completion (horizontal line from 0 to 2)
    start_line(0, 0, 2, 0);
    wait_for_raster();
    
    // Read first pixel
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    // Read second pixel
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    // Read third pixel (should complete line)
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    
    // Check busy deasserted
    if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted after line complete");
    if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after line complete");
end
endtask

// Task: check horizontal line
task check_horizontal_line;
begin
    test_count = test_count + 1;
    reset_dut();
    
    start_line(0, 0, 5, 0);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    
    if (x_major_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: horizontal line should be x-major");
end
endtask

// Task: check vertical line
task check_vertical_line;
begin
    test_count = test_count + 1;
    reset_dut();
    
    start_line(0, 0, 0, 5);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    
    if (x_major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: vertical line should be y-major");
end
endtask

// Task: check single point
task check_single_point;
begin
    test_count = test_count + 1;
    reset_dut();
    
    start_line(3, 4, 3, 4);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 3) $fatal(1, "[REQ_WAIT_STATE] FAIL: single point major_o incorrect");
    if (minor_o !== 4) $fatal(1, "[REQ_WAIT_STATE] FAIL: single point minor_o incorrect");
end
endtask

// Task: check reversed coordinates
task check_reversed_coords;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test x reversed
    start_line(10, 0, 0, 5);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: x reversed major_o incorrect");
    
    // Test y reversed
    reset_dut();
    start_line(0, 10, 5, 0);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: y reversed major_o incorrect");
end
endtask

// Main test sequence
initial begin
    $display("Starting Bresenham Line Testbench");
    
    // Run all tests
    check_reset();
    check_wait_state();
    check_line_prep();
    check_line_state_init();
    check_raster_validity();
    check_raster_pos_slope();
    check_raster_neg_slope();
    check_raster_done();
    check_horizontal_line();
    check_vertical_line();
    check_single_point();
    check_reversed_coords();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
