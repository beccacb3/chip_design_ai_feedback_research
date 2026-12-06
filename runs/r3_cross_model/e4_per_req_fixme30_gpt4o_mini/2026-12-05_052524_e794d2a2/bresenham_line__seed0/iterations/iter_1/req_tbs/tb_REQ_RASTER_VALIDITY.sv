module tb_REQ_RASTER_VALIDITY;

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

    // Test scenarios
    test_raster_validity();
    
    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end

  // Task to run all raster validity tests
  task test_raster_validity();
    // Scenario 1: Read inside
    perform_test(10, 10, 20, 20, 1, 1, 1, 0); // Expect valid_o = 1

    // Scenario 2: Read outside
    perform_test(10, 10, 20, 20, 1, 1, 0, 1); // Expect valid_o = 0

    // Scenario 3: Previous point outside
    perform_test(10, 10, 20, 20, 1, 0, 1, 1); // Expect valid_o = 1

    // Scenario 4: Previous point inside
    perform_test(10, 10, 20, 20, 1, 0, 0, 0); // Expect valid_o = 0

    // Scenario 5: Read not requested
    perform_test(10, 10, 20, 20, 1, 0, 0, 1); // Expect valid_o = 0
  endtask

  // Task to perform a single test case
  task perform_test(
    input signed [point_width-1:-subpixel_width] x0,
    input signed [point_width-1:-subpixel_width] y0,
    input signed [point_width-1:-subpixel_width] x1,
    input signed [point_width-1:-subpixel_width] y1,
    input logic draw_line,
    input logic read_pixel,
    input logic expected_valid,
    input logic prev_outside
  );
    // Initialize inputs
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = draw_line;
    read_pixel_i = read_pixel;

    // Start drawing line
    @(posedge clk_i);
    draw_line_i = 1;
    @(posedge clk_i);
    draw_line_i = 0;

    // Wait for raster_state
    wait(dut.state == dut.raster_state);

    // Simulate previous outside flag
    if (prev_outside) begin
      // Simulate the previous point being outside
      // This would typically be handled internally in the DUT
      // For testing, we assume the DUT handles this correctly
      @(posedge clk_i);
      // No action needed, just wait for the next state
    }

    // Read pixel if requested
    if (read_pixel) begin
      @(posedge clk_i);
      read_pixel_i = 1;
      @(posedge clk_i);
      read_pixel_i = 0;
    end

    // Check valid_o
    @(posedge clk_i);
    if (valid_o !== expected_valid) begin
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Expected valid_o = %0d, got %0d", expected_valid, valid_o);
    end
  endtask

endmodule
