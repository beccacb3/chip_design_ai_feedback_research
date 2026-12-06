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

  // Task to check outputs
  task check_outputs(
    input logic expected_x_major,
    input signed [point_width-1:0] expected_major,
    input signed [point_width-1:0] expected_minor,
    input logic expected_busy,
    input logic expected_valid
  );
    #1; // Wait for outputs to settle
    if (x_major_o !== expected_x_major) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected x_major_o to be %0d.", expected_x_major);
    if (major_o !== expected_major) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected major_o to be %0d.", expected_major);
    if (minor_o !== expected_minor) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected minor_o to be %0d.", expected_minor);
    if (busy_o !== expected_busy) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected busy_o to be %0d.", expected_busy);
    if (valid_o !== expected_valid) 
      $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] Expected valid_o to be %0d.", expected_valid);
  endtask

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
    #1; // Additional delay to ensure outputs are stable
    check_outputs(1, 10, 10, 1, 1); // Check outputs for x_major_init

    // Test case 2: y_major_init
    pixel0_x_i = 10; pixel0_y_i = 10; // Starting point
    pixel1_x_i = 15; pixel1_y_i = 20; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Additional delay to ensure outputs are stable
    check_outputs(0, 10, 10, 1, 1); // Check outputs for y_major_init

    // Test case 3: left_inside
    pixel0_x_i = 5; pixel0_y_i = 5; // Starting point
    pixel1_x_i = 15; pixel1_y_i = 10; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Additional delay to ensure outputs are stable
    check_outputs(1, 5, 5, 1, 1); // Check outputs for left_inside

    // Test case 4: left_outside
    pixel0_x_i = -10; pixel0_y_i = -10; // Starting point (outside)
    pixel1_x_i = 10; pixel1_y_i = 10; // Ending point
    draw_line_i = 1; // Start drawing
    #10 draw_line_i = 0; // Release draw signal

    // Wait for line_state
    wait(dut.state == dut.line_state);
    #1; // Additional delay to ensure outputs are stable
    check_outputs(0, -10, -10, 1, 0); // Check outputs for left_outside

    // If all tests pass
    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end

endmodule
