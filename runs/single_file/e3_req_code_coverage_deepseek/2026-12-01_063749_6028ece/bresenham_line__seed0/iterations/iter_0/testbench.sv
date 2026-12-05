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
integer errors = 0;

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

// Task: wait for state
task wait_state(input integer target_state);
begin
    // Wait for DUT to reach target state by checking outputs
    // Since state is internal, we infer from outputs
    case(target_state)
        WAIT: begin
            // Wait until not busy and not valid
            while (busy_o || valid_o) @(posedge clk_i);
        end
        PREP: begin
            // Wait until busy is set
            while (!busy_o) @(posedge clk_i);
        end
        INIT: begin
            // Wait until busy and valid are set
            while (!busy_o) @(posedge clk_i);
        end
        RASTER: begin
            // Wait until busy and valid are set
            while (!busy_o) @(posedge clk_i);
        end
    endcase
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

// Task: check reset behavior
task check_reset;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Check outputs after reset
    if (busy_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset");
    end
    if (valid_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset");
    end
    if (x_major_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: x_major_o not deasserted after reset");
    end
    if (major_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
    end
    if (minor_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
    end
    
    // Check reset release
    @(posedge clk_i);
    #1;
    if (busy_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset release");
    end
    if (valid_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset release");
    end
end
endtask

// Task: check wait state behavior
task check_wait_state;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Check idle in wait state
    if (busy_o !== 0) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o high in wait state");
    end
    if (valid_o !== 0) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o high in wait state");
    end
    
    // Start line drawing
    start_line(0, 0, 10, 5);
    
    // Check busy goes high
    if (busy_o !== 1) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set after draw_line_i");
    end
    if (valid_o !== 0) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
    end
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
    if (x_major_o !== 1) begin
        $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not set for x-major line");
    end
    
    // Test y-major selection
    reset_dut();
    start_line(0, 0, 5, 10);
    @(posedge clk_i);
    #1;
    if (x_major_o !== 0) begin
        $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for y-major line");
    end
    
    // Test equal deltas (should be y-major)
    reset_dut();
    start_line(0, 0, 5, 5);
    @(posedge clk_i);
    #1;
    if (x_major_o !== 0) begin
        $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for equal deltas");
    end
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
    if (major_o !== 0) begin
        $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x-major");
    end
    if (minor_o !== 0) begin
        $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for x-major");
    end
    
    // Test y-major initialization
    reset_dut();
    start_line(0, 0, 5, 10);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    if (major_o !== 0) begin
        $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for y-major");
    end
    if (minor_o !== 0) begin
        $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for y-major");
    end
end
endtask

// Task: check raster validity
task check_raster_validity;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test read inside screen
    start_line(0, 0, 10, 5);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    if (valid_o !== 1) begin
        $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set for inside screen");
    end
    
    // Test read not requested
    @(posedge clk_i);
    #1;
    if (valid_o !== 0) begin
        $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o set without read request");
    end
end
endtask

// Task: check raster step positive slope
task check_raster_pos_slope;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test x-major positive slope
    start_line(0, 0, 10, 5);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    
    // Check major increment
    if (major_o !== 1) begin
        $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for x-major");
    end
    
    // Test y-major positive slope
    reset_dut();
    start_line(0, 0, 5, 10);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    
    if (major_o !== 1) begin
        $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for y-major");
    end
end
endtask

// Task: check raster step negative slope
task check_raster_neg_slope;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test y-major negative slope
    start_line(0, 10, 5, 0);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    
    // Check major decrement for y-major
    if (major_o !== 9) begin
        $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not decremented for y-major");
    end
    
    // Test x-major negative slope
    reset_dut();
    start_line(0, 10, 10, 0);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    
    if (major_o !== 1) begin
        $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not incremented for x-major");
    end
end
endtask

// Task: check raster done
task check_raster_done;
begin
    test_count = test_count + 1;
    reset_dut();
    
    // Test line completion
    start_line(0, 0, 2, 0);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    @(posedge clk_i);
    #1;
    read_pixel_i = 1;
    @(posedge clk_i);
    #1;
    read_pixel_i = 0;
    
    // Check busy deasserted
    if (busy_o !== 0) begin
        $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted after line complete");
    end
    if (valid_o !== 0) begin
        $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after line complete");
    end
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
    
    if (x_major_o !== 1) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: horizontal line should be x-major");
    end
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
    
    if (x_major_o !== 0) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: vertical line should be y-major");
    end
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
    
    if (major_o !== 3) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: single point major_o incorrect");
    end
    if (minor_o !== 4) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: single point minor_o incorrect");
    end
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
    
    if (major_o !== 0) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: x reversed major_o incorrect");
    end
    
    // Test y reversed
    reset_dut();
    start_line(0, 10, 5, 0);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    
    if (major_o !== 0) begin
        $fatal(1, "[REQ_WAIT_STATE] FAIL: y reversed major_o incorrect");
    end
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
