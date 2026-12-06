module tb_REQ_RASTER_STEP_NEG_SLOPE;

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
    #10;
    rst_i = 0;
    #10;

    // Test negative slope for y-major line
    test_neg_slope_y_major();
    
    // Test negative slope for x-major line
    test_neg_slope_x_major();
    
    // Test negative slope with increment in minor
    test_neg_slope_inc_minor();
    
    // Test negative slope with no increment in minor
    test_neg_slope_no_inc_minor();

    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end

  // Task to test negative slope for y-major line
  task test_neg_slope_y_major();
    pixel0_x_i = 10; pixel0_y_i = 10; // Start point
    pixel1_x_i = 10; pixel1_y_i = 5;   // End point
    draw_line_i = 1;
    #10; // Wait for the line preparation
    draw_line_i = 0;

    // Wait for valid output
    wait(valid_o);
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected y-major line, got x_major_o = %b", x_major_o);
    
    // Check the output coordinates
    if (major_o !== 10 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (10, 10), got (%0d, %0d)", major_o, minor_o);
    
    // Read pixel and check next
    read_pixel_i = 1;
    #10; // Wait for the DUT to process
    read_pixel_i = 0;

    wait(valid_o);
    if (major_o !== 10 || minor_o !== 9) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (10, 9), got (%0d, %0d)", major_o, minor_o);
    
    // Read pixel and check next
    read_pixel_i = 1;
    #10; // Wait for the DUT to process
    read_pixel_i = 0;

    wait(valid_o);
    if (major_o !== 10 || minor_o !== 8) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (10, 8), got (%0d, %0d)", major_o, minor_o);
  endtask

  // Task to test negative slope for x-major line
  task test_neg_slope_x_major();
    pixel0_x_i = 10; pixel0_y_i = 10; // Start point
    pixel1_x_i = 5; pixel1_y_i = 10;   // End point
    draw_line_i = 1;
    #10; // Wait for the line preparation
    draw_line_i = 0;

    // Wait for valid output
    wait(valid_o);
    if (x_major_o !== 1) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected x-major line, got x_major_o = %b", x_major_o);
    
    // Check the output coordinates
    if (major_o !== 10 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (10, 10), got (%0d, %0d)", major_o, minor_o);
    
    // Read pixel and check next
    read_pixel_i = 1;
    #10; // Wait for the DUT to process
    read_pixel_i = 0;

    wait(valid_o);
    if (major_o !== 9 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (9, 10), got (%0d, %0d)", major_o, minor_o);
    
    // Read pixel and check next
    read_pixel_i = 1;
    #10; // Wait for the DUT to process
    read_pixel_i = 0;

    wait(valid_o);
    if (major_o !== 8 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (8, 10), got (%0d, %0d)", major_o, minor_o);
  endtask

  // Task to test negative slope with increment in minor
  task test_neg_slope_inc_minor();
    pixel0_x_i = 10; pixel0_y_i = 10; // Start point
    pixel1_x_i = 8; pixel1_y_i = 5;    // End point
    draw_line_i = 1;
    #10; // Wait for the line preparation
    draw_line_i = 0;

    // Wait for valid output
    wait(valid_o);
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected y-major line, got x_major_o = %b", x_major_o);
    
    // Check the output coordinates
    if (major_o !== 10 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (10, 10), got (%0d, %0d)", major_o, minor_o);
    
    // Read pixel and check next
    read_pixel_i = 1;
    #10; // Wait for the DUT to process
    read_pixel_i = 0;

    wait(valid_o);
    if (major_o !== 9 || minor_o !== 9) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (9, 9), got (%0d, %0d)", major_o, minor_o);
  endtask

  // Task to test negative slope with no increment in minor
  task test_neg_slope_no_inc_minor();
    pixel0_x_i = 10; pixel0_y_i = 10; // Start point
    pixel1_x_i = 8; pixel1_y_i = 9;    // End point
    draw_line_i = 1;
    #10; // Wait for the line preparation
    draw_line_i = 0;

    // Wait for valid output
    wait(valid_o);
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected y-major line, got x_major_o = %b", x_major_o);
    
    // Check the output coordinates
    if (major_o !== 10 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (10, 10), got (%0d, %0d)", major_o, minor_o);
    
    // Read pixel and check next
    read_pixel_i = 1;
    #10; // Wait for the DUT to process
    read_pixel_i = 0;

    wait(valid_o);
    if (major_o !== 9 || minor_o !== 10) 
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Expected (9, 10), got (%0d, %0d)", major_o, minor_o);
  endtask

endmodule
