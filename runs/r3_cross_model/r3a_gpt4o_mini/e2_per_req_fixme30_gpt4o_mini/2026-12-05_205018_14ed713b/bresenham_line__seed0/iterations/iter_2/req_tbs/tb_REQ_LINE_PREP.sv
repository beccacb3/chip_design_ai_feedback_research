module tb_REQ_LINE_PREP;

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
  wire x_major_o;
  wire signed [point_width-1:0] major_o;
  wire signed [point_width-1:0] minor_o;
  wire valid_o;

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
    .x_major_o(x_major_o),
    .major_o(major_o),
    .minor_o(minor_o),
    .valid_o(valid_o)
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
    #20 rst_i = 0; // Extended reset duration

    // Test case 1: x_major_selected
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 10; pixel1_y_i = 5;
    draw_line_i = 1; #10; // Start drawing
    draw_line_i = 0; 
    wait_for_busy(); // Wait for DUT to process
    check_major_axis(1); // Expect x_major_o = 1
    #10;

    // Test case 2: y_major_selected
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 5; pixel1_y_i = 10;
    draw_line_i = 1; #10; // Start drawing
    draw_line_i = 0; 
    wait_for_busy(); // Wait for DUT to process
    check_major_axis(0); // Expect x_major_o = 0
    #10;

    // Test case 3: equal_axis_deltas
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 5; pixel1_y_i = 5;
    draw_line_i = 1; #10; // Start drawing
    draw_line_i = 0; 
    wait_for_busy(); // Wait for DUT to process
    check_major_axis(1); // Expect x_major_o = 1 (arbitrary choice for equal deltas)
    #10;

    // End of tests
    $display("PASS: [REQ_LINE_PREP]");
    $finish;
  end

  // Wait for the busy output to go low
  task wait_for_busy();
    wait(!busy_o);
  endtask

  // Check the major axis output
  task check_major_axis(input bit expected_x_major);
    if (x_major_o !== expected_x_major) begin
      $fatal(1, "FAIL: [REQ_LINE_PREP] Major axis check failed. Expected: %0d, Got: %0d", expected_x_major, x_major_o);
    end
  endtask

endmodule
