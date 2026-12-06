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

  // Reset and test scenarios
  initial begin
    // Reset DUT
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;

    // Test scenarios
    test_raster_validity(10, 10, 20, 20, 1, 1); // read_inside
    test_raster_validity(10, 10, 20, 20, 0, 1); // read_not_requested
    test_raster_validity(10, 10, 20, 20, 1, 0); // read_outside
    test_raster_validity(10, 10, 20, 20, 0, 0); // read_not_requested
    test_raster_validity(10, 10, 20, 20, 1, 1); // prev_inside
    test_raster_validity(10, 10, 20, 20, 0, 1); // prev_outside

    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end

  // Task to test raster validity
  task test_raster_validity(
    input signed [point_width-1:-subpixel_width] x0,
    input signed [point_width-1:-subpixel_width] y0,
    input signed [point_width-1:-subpixel_width] x1,
    input signed [point_width-1:-subpixel_width] y1,
    input logic read_pixel,
    input logic prev_outside
  );
    // Initialize inputs
    pixel0_x_i = x0;
    pixel0_y_i = y0;
    pixel1_x_i = x1;
    pixel1_y_i = y1;
    draw_line_i = 1;
    read_pixel_i = read_pixel;

    // Start drawing line
    #10;
    draw_line_i = 0;

    // Wait for the DUT to process the draw_line_i signal
    #10;

    // Assert read_pixel_i to allow valid_o to be updated
    read_pixel_i = 1;
    #10; // Wait for the output to settle

    // Check if valid_o is updated correctly
    if (prev_outside) begin
      // Check if valid_o is low when previous point is outside
      if (valid_o !== 0) begin
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o should be low when previous point is outside and read is requested.");
      end
    end else begin
      // Check if valid_o is high when previous point is inside
      if (valid_o !== 1) begin
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o should be high when previous point is inside and read is requested.");
      end
    end

    // Check if previously_outside_screen flag is updated correctly
    if (valid_o) begin
      if (prev_outside) begin
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] previously_outside_screen should be updated to false when valid_o is high.");
      end
    end else begin
      if (!prev_outside) begin
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] previously_outside_screen should be updated to true when valid_o is low.");
      end
    end

    // Wait for next clock cycle
    #10;
    read_pixel_i = 0; // Deassert read_pixel_i
  endtask

endmodule
