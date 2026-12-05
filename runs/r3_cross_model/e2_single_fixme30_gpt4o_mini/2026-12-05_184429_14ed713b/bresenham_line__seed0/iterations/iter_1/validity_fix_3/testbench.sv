module tb_bresenham_line;

  // Parameters
  localparam POINT_WIDTH = 16;
  localparam SUBPIXEL_WIDTH = 16;

  // DUT Signals
  reg clk_i;
  reg rst_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
  reg draw_line_i;
  reg read_pixel_i;
  wire busy_o;
  wire valid_o;
  wire signed [POINT_WIDTH-1:0] major_o;
  wire signed [POINT_WIDTH-1:0] minor_o;
  wire x_major_o;

  // Instantiate the DUT
  bresenham_line #(.point_width(POINT_WIDTH), .subpixel_width(SUBPIXEL_WIDTH)) dut (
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

    // Test cases
    test_reset();
    test_wait_state();
    test_line_prep();
    test_line_state_init();
    test_raster_validity();
    test_raster_step_pos_slope();
    test_raster_step_neg_slope();
    test_raster_done();

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to test reset functionality
  task test_reset();
    rst_i = 1; #10;
    if (busy_o !== 0 || valid_o !== 0 || x_major_o !== 0) 
      $fatal(1, "[REQ_RESET] FAIL: Reset did not clear outputs.");
    rst_i = 0; #10;
  endtask

  // Task to test wait state functionality
  task test_wait_state();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 20; pixel1_y_i = 20;
    draw_line_i = 0; read_pixel_i = 0; #10;

    if (busy_o !== 0) 
      $fatal(1, "[REQ_WAIT_STATE] FAIL: Module should be idle.");

    draw_line_i = 1; #10;
    if (busy_o !== 1) 
      $fatal(1, "[REQ_WAIT_STATE] FAIL: Module should be busy after draw_line_i.");
    
    // Check for various scenarios
    check_draw_line(10, 10, 20, 20); // Normal case
    check_draw_line(20, 20, 10, 10); // Reversed case
    check_draw_line(10, 20, 10, 10); // Vertical line
    check_draw_line(10, 10, 10, 20); // Vertical line reversed
    check_draw_line(10, 10, 10, 10); // Single point
  endtask

  // Task to check draw line scenarios
  task check_draw_line(input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
                       input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
                       input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
                       input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1);
    pixel0_x_i = x0; pixel0_y_i = y0;
    pixel1_x_i = x1; pixel1_y_i = y1;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
  endtask

  // Task to test line preparation state
  task test_line_prep();
    // Test for major axis determination
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 20; pixel1_y_i = 20;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    if (x_major_o !== 1) 
      $fatal(1, "[REQ_LINE_PREP] FAIL: Major axis should be X.");

    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 20;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    if (x_major_o !== 0) 
      $fatal(1, "[REQ_LINE_PREP] FAIL: Major axis should be Y.");
  endtask

  // Task to test line state initialization
  task test_line_state_init();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 20; pixel1_y_i = 20;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    if (major_o !== 10 || minor_o !== 10) 
      $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: Initial coordinates incorrect.");

    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 20;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    if (major_o !== 10 || minor_o !== 10) 
      $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: Initial coordinates incorrect for Y major.");
  endtask

  // Task to test raster validity
  task test_raster_validity();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 20; pixel1_y_i = 20;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    read_pixel_i = 1; #10;
    if (valid_o !== 1) 
      $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: Valid output should be high.");

    read_pixel_i = 0; #10;
    if (valid_o !== 0) 
      $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: Valid output should be low after read.");
  endtask

  // Task to test raster step with positive slope
  task test_raster_step_pos_slope();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 20; pixel1_y_i = 15;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    read_pixel_i = 1; #10;
    if (major_o !== 11 || minor_o !== 10) 
      $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: Incorrect coordinates for positive slope.");
  endtask

  // Task to test raster step with negative slope
  task test_raster_step_neg_slope();
    pixel0_x_i = 10; pixel0_y_i = 20; pixel1_x_i = 20; pixel1_y_i = 10;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    read_pixel_i = 1; #10;
    if (major_o !== 11 || minor_o !== 19) 
      $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: Incorrect coordinates for negative slope.");
  endtask

  // Task to test raster done state
  task test_raster_done();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 10;
    draw_line_i = 1; #10;
    draw_line_i = 0; #10;
    #10; // Wait for state transition

    read_pixel_i = 1; #10;
    if (busy_o !== 0) 
      $fatal(1, "[REQ_RASTER_DONE] FAIL: Module should be idle after line complete.");
  endtask

endmodule
