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

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;

    // Test cases for positive slope with x-major
    test_pos_slope_x_major();
    
    // Test cases for positive slope with y-major
    test_pos_slope_y_major();

    // End simulation
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    $finish;
  end

  // Task to test positive slope with x-major
  task test_pos_slope_x_major();
    // Test case: (0, 0) to (5, 3)
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 5; pixel1_y_i = 3;
    draw_line_i = 1; read_pixel_i = 0;
    #10; // Wait for the line preparation

    // Check the outputs
    check_outputs(1, 0, 0, 1); // Expecting major_o = 0, minor_o = 0, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read first pixel

    check_outputs(1, 1, 1, 1); // Expecting major_o = 1, minor_o = 1, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read second pixel

    check_outputs(1, 2, 2, 1); // Expecting major_o = 2, minor_o = 2, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read third pixel

    check_outputs(1, 3, 3, 1); // Expecting major_o = 3, minor_o = 3, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read fourth pixel

    check_outputs(1, 4, 3, 1); // Expecting major_o = 4, minor_o = 3, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read fifth pixel

    check_outputs(1, 5, 3, 0); // Expecting valid_o = 0 after reaching the goal
  endtask

  // Task to test positive slope with y-major
  task test_pos_slope_y_major();
    // Test case: (0, 0) to (3, 5)
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 3; pixel1_y_i = 5;
    draw_line_i = 1; read_pixel_i = 0;
    #10; // Wait for the line preparation

    // Check the outputs
    check_outputs(0, 0, 0, 1); // Expecting major_o = 0, minor_o = 0, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read first pixel

    check_outputs(0, 1, 1, 1); // Expecting major_o = 1, minor_o = 1, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read second pixel

    check_outputs(0, 2, 2, 1); // Expecting major_o = 2, minor_o = 2, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read third pixel

    check_outputs(0, 3, 3, 1); // Expecting major_o = 3, minor_o = 3, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read fourth pixel

    check_outputs(0, 3, 4, 1); // Expecting major_o = 3, minor_o = 4, valid_o = 1
    read_pixel_i = 1; #10; read_pixel_i = 0; // Read fifth pixel

    check_outputs(0, 3, 5, 0); // Expecting valid_o = 0 after reaching the goal
  endtask

  // Task to check outputs
  task check_outputs(input logic expected_x_major, input signed [point_width-1:0] expected_major, 
                     input signed [point_width-1:0] expected_minor, input logic expected_valid);
    // Wait for outputs to settle
    #5;
    if (x_major_o !== expected_x_major) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o mismatch");
    if (major_o !== expected_major) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major_o mismatch");
    if (minor_o !== expected_minor) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor_o mismatch");
    if (valid_o !== expected_valid) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] valid_o mismatch");
  endtask

endmodule
