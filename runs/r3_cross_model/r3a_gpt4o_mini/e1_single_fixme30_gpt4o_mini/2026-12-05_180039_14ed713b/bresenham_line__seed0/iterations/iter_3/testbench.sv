module tb_bresenham_line;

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
    #20; // Extended reset duration
    rst_i = 0;
    #10;

    // Test cases
    test_line(0, 0, 10, 10); // Diagonal line
    test_line(0, 0, 10, 0);  // Horizontal line
    test_line(0, 0, 0, 10);  // Vertical line
    test_line(-5, -5, 5, 5); // Diagonal line with negative coordinates
    test_line(5, 5, -5, -5); // Reverse diagonal line
    test_line(0, 0, 0, 0);   // Single point line
    test_line(10, 10, 0, 0); // Reverse line

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to test a line
  task test_line(
    input signed [point_width-1:-subpixel_width] x0,
    input signed [point_width-1:-subpixel_width] y0,
    input signed [point_width-1:-subpixel_width] x1,
    input signed [point_width-1:-subpixel_width] y1
  );
    integer i;
    signed [point_width-1:0] expected_major_min, expected_major_max;
    signed [point_width-1:0] expected_minor_min, expected_minor_max;
    begin
      // Initialize inputs
      pixel0_x_i = x0;
      pixel0_y_i = y0;
      pixel1_x_i = x1;
      pixel1_y_i = y1;
      draw_line_i = 1;
      read_pixel_i = 0;

      // Wait for the DUT to process
      @(posedge clk_i);
      draw_line_i = 0;

      // Wait until busy_o goes low
      wait(busy_o == 1);
      wait(busy_o == 0);

      // Determine expected ranges based on major axis
      if (x_major_o) begin
        expected_major_min = (x0 < x1) ? x0 : x1;
        expected_major_max = (x0 < x1) ? x1 : x0;
        expected_minor_min = (y0 < y1) ? y0 : y1;
        expected_minor_max = (y0 < y1) ? y1 : y0;
      end else begin
        expected_major_min = (y0 < y1) ? y0 : y1;
        expected_major_max = (y0 < y1) ? y1 : y0;
        expected_minor_min = (x0 < x1) ? x0 : x1;
        expected_minor_max = (x0 < x1) ? x1 : x0;
      end

      // Read pixels until valid_o goes low
      for (i = 0; valid_o; i++) begin
        @(posedge clk_i);
        read_pixel_i = 1;
        @(posedge clk_i);
        read_pixel_i = 0;

        // Check outputs
        if (valid_o) begin
          // Check if the coordinates are within expected range
          if (x_major_o) begin
            if (major_o < expected_major_min || major_o > expected_major_max) begin
              $fatal(1, "FAIL: major_o out of range for horizontal line");
            end
          end else begin
            if (minor_o < expected_minor_min || minor_o > expected_minor_max) begin
              $fatal(1, "FAIL: minor_o out of range for vertical line");
            end
          end
        end
      end

      // Ensure valid_o goes low after all pixels are read
      if (valid_o) begin
        $fatal(1, "FAIL: valid_o did not go low after reading all pixels");
      end
    end
  endtask

endmodule
