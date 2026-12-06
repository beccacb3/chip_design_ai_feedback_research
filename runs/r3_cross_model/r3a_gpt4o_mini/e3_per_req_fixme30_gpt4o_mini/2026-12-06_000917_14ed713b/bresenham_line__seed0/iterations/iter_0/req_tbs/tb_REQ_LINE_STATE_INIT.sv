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
    draw_line_i = 0;
    read_pixel_i = 0;
    #10 rst_i = 0; // Release reset

    // Test case 1: x_major_init
    pixel0_x_i = 10; pixel0_y_i = 10; // Starting point
    pixel1_x_i = 20; pixel1_y_i = 15; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Wait for outputs to settle

    // Check outputs for x_major_init
    if (!x_major_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected x_major_o to be high for x-major line.");
    if (major_o !== 10) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_o to be 10.");
    if (minor_o !== 10) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected minor_o to be 10.");
    if (dut.major_goal !== 20) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_goal to be 20.");
    if (!busy_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected busy_o to be high.");
    if (!valid_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected valid_o to be high.");

    // Test case 2: y_major_init
    pixel0_x_i = 10; pixel0_y_i = 10; // Starting point
    pixel1_x_i = 15; pixel1_y_i = 20; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Wait for outputs to settle

    // Check outputs for y_major_init
    if (x_major_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected x_major_o to be low for y-major line.");
    if (major_o !== 10) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_o to be 10.");
    if (minor_o !== 10) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected minor_o to be 10.");
    if (dut.major_goal !== 20) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_goal to be 20.");
    if (!busy_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected busy_o to be high.");
    if (!valid_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected valid_o to be high.");

    // Test case 3: left_inside
    pixel0_x_i = 5; pixel0_y_i = 5; // Starting point
    pixel1_x_i = 15; pixel1_y_i = 10; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Wait for outputs to settle

    // Check outputs for left_inside
    if (major_o !== 5) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_o to be 5 for left_inside.");
    if (minor_o !== 5) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected minor_o to be 5 for left_inside.");
    if (!valid_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected valid_o to be high for left_inside.");

    // Test case 4: left_outside
    pixel0_x_i = -10; pixel0_y_i = -10; // Starting point (outside)
    pixel1_x_i = 10; pixel1_y_i = 10; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Wait for outputs to settle

    // Check outputs for left_outside
    if (major_o !== -10) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_o to be -10 for left_outside.");
    if (minor_o !== -10) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected minor_o to be -10 for left_outside.");
    if (valid_o) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected valid_o to be low for left_outside.");

    // If all tests pass
    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end

endmodule
