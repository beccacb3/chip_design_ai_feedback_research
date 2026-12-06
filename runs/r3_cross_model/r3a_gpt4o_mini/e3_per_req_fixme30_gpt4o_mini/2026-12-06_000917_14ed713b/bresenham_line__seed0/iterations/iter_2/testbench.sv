`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

  // Parameters
  localparam point_width = 16;
  localparam subpixel_width = 16;

  // DUT Signals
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

  // Instantiate the DUT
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
    .valid_o(valid_o),
    .major_o(major_o),
    .minor_o(minor_o),
    .x_major_o(x_major_o)
  );

  // Clock generation
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    pixel0_x_i = 0;
    pixel0_y_i = 0;
    pixel1_x_i = 0;
    pixel1_y_i = 0;
    draw_line_i = 0;
    read_pixel_i = 0;

    // Wait for a clock cycle
    @(posedge clk_i);
    
    // Release reset
    rst_i = 0;
    @(posedge clk_i);

    // Check initial state after reset
    if (busy_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o should be 0 after reset"); end
    if (valid_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o should be 0 after reset"); end
    if (x_major_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o should be 0 after reset"); end
    if (major_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] major_o should be 0 after reset"); end
    if (minor_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] minor_o should be 0 after reset"); end

    // Assert reset again
    rst_i = 1;
    @(posedge clk_i);
    
    // Check state during reset
    if (busy_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o should be 0 during reset"); end
    if (valid_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o should be 0 during reset"); end
    if (x_major_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o should be 0 during reset"); end
    if (major_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] major_o should be 0 during reset"); end
    if (minor_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] minor_o should be 0 during reset"); end

    // Release reset
    rst_i = 0;
    @(posedge clk_i);

    // Final check after reset release
    if (busy_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o should be 0 after reset release"); end
    if (valid_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o should be 0 after reset release"); end
    if (x_major_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o should be 0 after reset release"); end
    if (major_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] major_o should be 0 after reset release"); end
    if (minor_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] minor_o should be 0 after reset release"); end

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_RASTER_STEP_POS_SLOPE =====
module tb_REQ_RASTER_STEP_POS_SLOPE;
    reg __req_done = 1'b0;

  // Parameters
  localparam point_width = 16;
  localparam subpixel_width = 16;

  // DUT Signals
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

  // Instantiate the DUT
  bresenham_line #(.point_width(point_width), .subpixel_width(subpixel_width)) dut (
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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst_i = 1;
    draw_line_i = 0;
    read_pixel_i = 0;
    #10;
    rst_i = 0;

    // Test cases
    test_pos_slope_x_major();
    test_pos_slope_y_major();
    test_pos_slope_inc_minor();
    test_pos_slope_no_inc_minor();

    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test positive slope with x-major
  task test_pos_slope_x_major();
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 5; pixel1_y_i = 3; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    draw_line_i = 0; // Reset draw line signal

    // Check outputs in raster_state
    repeat (10) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o); end
        end
      end
    end

    // Final check
    if (valid_o) begin
      if (major_o !== 5 || minor_o !== 3) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (5,3) but got (%0d,%0d)", major_o, minor_o); end
      end
    end
  endtask

  // Task to test positive slope with y-major
  task test_pos_slope_y_major();
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 3; pixel1_y_i = 5; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    draw_line_i = 0; // Reset draw line signal

    // Check outputs in raster_state
    repeat (10) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o); end
        end
      end
    end

    // Final check
    if (valid_o) begin
      if (major_o !== 3 || minor_o !== 5) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (3,5) but got (%0d,%0d)", major_o, minor_o); end
      end
    end
  endtask

  // Task to test incrementing minor coordinate
  task test_pos_slope_inc_minor();
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 4; pixel1_y_i = 2; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    draw_line_i = 0; // Reset draw line signal

    // Check outputs in raster_state
    repeat (10) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o); end
        end
      end
    end

    // Final check
    if (valid_o) begin
      if (major_o !== 4 || minor_o !== 2) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (4,2) but got (%0d,%0d)", major_o, minor_o); end
      end
    end
  endtask

  // Task to test no incrementing minor coordinate
  task test_pos_slope_no_inc_minor();
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 6; pixel1_y_i = 1; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    draw_line_i = 0; // Reset draw line signal

    // Check outputs in raster_state
    repeat (10) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o); end
        end
      end
    end

    // Final check
    if (valid_o) begin
      if (major_o !== 6 || minor_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (6,1) but got (%0d,%0d)", major_o, minor_o); end
      end
    end
  endtask

endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
