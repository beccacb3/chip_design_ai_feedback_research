module tb_REQ_WAIT_STATE;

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
    draw_line_i = 0;
    read_pixel_i = 0;
    #10 rst_i = 0; // Release reset
    #10 test_draw_started();
    #10 test_x_reversed();
    #10 test_x_normal();
    #10 test_y_reversed();
    #10 test_y_normal();
    #10 test_horizontal_line();
    #10 test_vertical_line();
    #10 test_single_point();
    $display("PASS: [REQ_WAIT_STATE]");
    $finish;
  end

  // Test tasks
  task test_draw_started();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 20; pixel1_y_i = 20;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_x_reversed();
    pixel0_x_i = 20; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 20;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_x_normal();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 30; pixel1_y_i = 20;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_y_reversed();
    pixel0_x_i = 10; pixel0_y_i = 20; pixel1_x_i = 10; pixel1_y_i = 10;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 20); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_y_normal();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 30;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_horizontal_line();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 30; pixel1_y_i = 10;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_vertical_line();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 30;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  task test_single_point();
    pixel0_x_i = 10; pixel0_y_i = 10; pixel1_x_i = 10; pixel1_y_i = 10;
    draw_line_i = 1; #10; // Assert draw_line_i
    draw_line_i = 0; #10; // Deassert draw_line_i
    check_state(1, 0, 10, 10); // busy_o, valid_o, major_o, minor_o
  endtask

  // Check state function
  task check_state(input busy_expected, input valid_expected, 
                   input signed [point_width-1:0] major_expected, 
                   input signed [point_width-1:0] minor_expected);
    #10; // Wait for state to settle
    if (busy_o !== busy_expected) 
      $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected busy_o=%0d, got %0d", busy_expected, busy_o);
    if (valid_o !== valid_expected) 
      $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected valid_o=%0d, got %0d", valid_expected, valid_o);
    if (major_o !== major_expected) 
      $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected major_o=%0d, got %0d", major_expected, major_o);
    if (minor_o !== minor_expected) 
      $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected minor_o=%0d, got %0d", minor_expected, minor_o);
  endtask

endmodule
