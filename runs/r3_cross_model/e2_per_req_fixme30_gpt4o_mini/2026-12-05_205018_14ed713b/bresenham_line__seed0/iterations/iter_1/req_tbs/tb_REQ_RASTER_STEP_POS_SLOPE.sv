module tb_REQ_RASTER_STEP_POS_SLOPE;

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
    #10;
    rst_i = 0;
    #10;

    // Test cases for positive slope with x-major
    test_pos_slope_x_major();
    
    // Test cases for positive slope with y-major
    test_pos_slope_y_major();

    // End simulation
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    $finish;
  end

  // Task to test positive slope with x-major
  task test_pos_slope_x_major();
    // Test case: (0, 0) to (5, 3)
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 5; pixel1_y_i = 3;
    draw_line_i = 1; read_pixel_i = 0;
    #10; // Wait for the line preparation
    draw_line_i = 0;

    // Read pixels
    repeat (6) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (major_o !== (pixel0_x_i + $urandom_range(0, 5))) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected major_o to be in range [0, 5]");
        end
        if (minor_o !== (pixel0_y_i + $urandom_range(0, 3))) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected minor_o to be in range [0, 3]");
        end
      end
      read_pixel_i = 1;
      #10;
      read_pixel_i = 0;
    end
  endtask

  // Task to test positive slope with y-major
  task test_pos_slope_y_major();
    // Test case: (0, 0) to (3, 5)
    pixel0_x_i = 0; pixel0_y_i = 0; pixel1_x_i = 3; pixel1_y_i = 5;
    draw_line_i = 1; read_pixel_i = 0;
    #10; // Wait for the line preparation
    draw_line_i = 0;

    // Read pixels
    repeat (6) begin
      #10; // Wait for valid output
      if (valid_o) begin
        if (minor_o !== (pixel0_y_i + $urandom_range(0, 5))) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected minor_o to be in range [0, 5]");
        end
        if (major_o !== (pixel0_x_i + $urandom_range(0, 3))) begin
          $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected major_o to be in range [0, 3]");
        end
      end
      read_pixel_i = 1;
      #10;
      read_pixel_i = 0;
    end
  endtask

endmodule
