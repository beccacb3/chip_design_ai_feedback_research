module tb_REQ_RESET;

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
      $fatal(1, "FAIL: [REQ_RESET] busy_o should be 0 after reset");
    if (valid_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] valid_o should be 0 after reset");
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] x_major_o should be 0 after reset");
    if (major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] major_o should be 0 after reset");
    if (minor_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] minor_o should be 0 after reset");

    // Assert reset again
    rst_i = 1;
    @(posedge clk_i);
    
    // Check state during reset
    if (busy_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] busy_o should be 0 during reset");
    if (valid_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] valid_o should be 0 during reset");
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] x_major_o should be 0 during reset");
    if (major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] major_o should be 0 during reset");
    if (minor_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] minor_o should be 0 during reset");

    // Release reset
    rst_i = 0;
    @(posedge clk_i);

    // Final check after reset release
    if (busy_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] busy_o should be 0 after reset release");
    if (valid_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] valid_o should be 0 after reset release");
    if (x_major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] x_major_o should be 0 after reset release");
    if (major_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] major_o should be 0 after reset release");
    if (minor_o !== 0) 
      $fatal(1, "FAIL: [REQ_RESET] minor_o should be 0 after reset release");

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
