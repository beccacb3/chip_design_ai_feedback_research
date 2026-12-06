module tb_REQ_RASTER_STEP_POS_SLOPE;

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
    $finish;
  end

  // Task to test positive slope with x-major
  task test_pos_slope_x_major();
    // Setup for a line with positive slope in x-major
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 5; pixel1_y_i = 3; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    while (busy_o) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o);
        end
      end
    end

    // Check final output
    if (valid_o) begin
      if (major_o !== 5 || minor_o !== 3) begin
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (5,3) but got (%0d,%0d)", major_o, minor_o);
      end
    end
    draw_line_i = 0; // Reset draw line signal
  endtask

  // Task to test positive slope with y-major
  task test_pos_slope_y_major();
    // Setup for a line with positive slope in y-major
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 3; pixel1_y_i = 5; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    while (busy_o) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o);
        end
      end
    end

    // Check final output
    if (valid_o) begin
      if (major_o !== 3 || minor_o !== 5) begin
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (3,5) but got (%0d,%0d)", major_o, minor_o);
      end
    end
    draw_line_i = 0; // Reset draw line signal
  endtask

  // Task to test incrementing minor coordinate
  task test_pos_slope_inc_minor();
    // Setup for a line that requires incrementing minor coordinate
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 4; pixel1_y_i = 2; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    while (busy_o) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o);
        end
      end
    end

    // Check final output
    if (valid_o) begin
      if (major_o !== 4 || minor_o !== 2) begin
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (4,2) but got (%0d,%0d)", major_o, minor_o);
      end
    end
    draw_line_i = 0; // Reset draw line signal
  endtask

  // Task to test no incrementing minor coordinate
  task test_pos_slope_no_inc_minor();
    // Setup for a line that does not require incrementing minor coordinate
    pixel0_x_i = 0; pixel0_y_i = 0; 
    pixel1_x_i = 6; pixel1_y_i = 1; 
    draw_line_i = 1;
    #10; // Wait for line preparation

    // Wait for busy to go low
    wait(busy_o == 1);
    while (busy_o) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== 0 || minor_o !== 0) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (0,0) but got (%0d,%0d)", major_o, minor_o);
        end
      end
    end

    // Check final output
    if (valid_o) begin
      if (major_o !== 6 || minor_o !== 1) begin
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (6,1) but got (%0d,%0d)", major_o, minor_o);
      end
    end
    draw_line_i = 0; // Reset draw line signal
  endtask

endmodule
