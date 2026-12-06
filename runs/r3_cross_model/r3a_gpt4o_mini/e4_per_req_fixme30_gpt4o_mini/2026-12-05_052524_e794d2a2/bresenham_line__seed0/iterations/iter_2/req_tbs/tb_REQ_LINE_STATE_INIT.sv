module tb_REQ_LINE_STATE_INIT;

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
    // Reset DUT
    rst_i = 1;
    #10;
    rst_i = 0;

    // Test cases
    test_x_major_init();
    test_y_major_init();
    test_left_inside();
    test_left_outside();

    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end

  // Task for x_major_init
  task test_x_major_init();
    pixel0_x_i = 16'sd0; // (0, 0)
    pixel0_y_i = 16'sd0;
    pixel1_x_i = 16'sd10; // (10, 0) - clear horizontal line
    pixel1_y_i = 16'sd0;
    draw_line_i = 1;
    #10; // Wait for the next clock edge
    draw_line_i = 0;

    // Wait for the line_state
    wait(dut.state == dut.line_state);
    #10; // Additional wait to ensure outputs are stable

    // Check outputs
    if (x_major_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o should be 1");
    if (major_o !== 16'sd0) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o should be 0");
    if (minor_o !== 16'sd0) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o should be 0");
    if (dut.major_goal !== 16'sd10) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal should be 10");
    if (busy_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o should be 1");
    if (valid_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o should be 1");
  endtask

  // Task for y_major_init
  task test_y_major_init();
    pixel0_x_i = 16'sd0; // (0, 0)
    pixel0_y_i = 16'sd0;
    pixel1_x_i = 16'sd0; // (0, 10) - clear vertical line
    pixel1_y_i = 16'sd10;
    draw_line_i = 1;
    #10; // Wait for the next clock edge
    draw_line_i = 0;

    // Wait for the line_state
    wait(dut.state == dut.line_state);
    #10; // Additional wait to ensure outputs are stable

    // Check outputs
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o should be 0");
    if (major_o !== 16'sd0) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o should be 0");
    if (minor_o !== 16'sd0) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o should be 0");
    if (dut.major_goal !== 16'sd10) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal should be 10");
    if (busy_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o should be 1");
    if (valid_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o should be 1");
  endtask

  // Task for left_inside
  task test_left_inside();
    pixel0_x_i = 16'sd5; // (5, 5)
    pixel0_y_i = 16'sd5;
    pixel1_x_i = 16'sd15; // (15, 15)
    pixel1_y_i = 16'sd15;
    draw_line_i = 1;
    #10; // Wait for the next clock edge
    draw_line_i = 0;

    // Wait for the line_state
    wait(dut.state == dut.line_state);
    #10; // Additional wait to ensure outputs are stable

    // Check outputs
    if (x_major_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o should be 1");
    if (major_o !== 16'sd5) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o should be 5");
    if (minor_o !== 16'sd5) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o should be 5");
    if (dut.major_goal !== 16'sd15) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal should be 15");
    if (busy_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o should be 1");
    if (valid_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o should be 1");
  endtask

  // Task for left_outside
  task test_left_outside();
    pixel0_x_i = 16'sd20; // (20, 20)
    pixel0_y_i = 16'sd20;
    pixel1_x_i = 16'sd30; // (30, 30)
    pixel1_y_i = 16'sd30;
    draw_line_i = 1;
    #10; // Wait for the next clock edge
    draw_line_i = 0;

    // Wait for the line_state
    wait(dut.state == dut.line_state);
    #10; // Additional wait to ensure outputs are stable

    // Check outputs
    if (x_major_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o should be 1");
    if (major_o !== 16'sd20) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o should be 20");
    if (minor_o !== 16'sd20) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o should be 20");
    if (dut.major_goal !== 16'sd30) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_goal should be 30");
    if (busy_o !== 1) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o should be 1");
    if (valid_o !== 0) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o should be 0");
  endtask

endmodule
