`timescale 1ns/1ps

module tb_REQ_RASTER_DONE;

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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT never became busy after draw_line_i");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT never became idle");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for line completion");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after line completion");
    end
    if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after line completion");
    end
    
    // Verify DUT is back in wait state by starting a new line
    start_line(0, 0, 3, 0);
    wait_for_busy();
    if (busy_o !== 1) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT not ready for new line after completion");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after line completion (no read)");
    end
    if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after line completion (no read)");
    end
    
    // Verify DUT is back in wait state
    start_line(0, 0, 1, 0);
    wait_for_busy();
    if (busy_o !== 1) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT not ready for new line after completion (no read)");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after vertical line completion");
    end
    if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after vertical line completion");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after diagonal line completion");
    end
    if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after diagonal line completion");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after negative slope line completion");
    end
    if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after negative slope line completion");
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
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not deasserted after single pixel line completion");
    end
    if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared after single pixel line completion");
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
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: [REQ_RASTER_DONE] Global timeout - testbench stuck");
end

endmodule
