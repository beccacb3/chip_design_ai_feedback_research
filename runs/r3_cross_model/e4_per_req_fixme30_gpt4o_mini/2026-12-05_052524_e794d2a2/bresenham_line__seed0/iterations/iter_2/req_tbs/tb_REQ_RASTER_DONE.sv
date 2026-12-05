module tb_REQ_RASTER_DONE;

  // Parameters
  localparam POINT_WIDTH = 16;
  localparam SUBPIXEL_WIDTH = 16;

  // DUT Signals
  reg clk_i;
  reg rst_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
  reg signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
  reg draw_line_i;
  reg read_pixel_i;
  wire busy_o;
  wire valid_o;
  wire signed [POINT_WIDTH-1:0] major_o;
  wire signed [POINT_WIDTH-1:0] minor_o;
  wire x_major_o;

  // Instantiate the DUT
  bresenham_line #(.point_width(POINT_WIDTH), .subpixel_width(SUBPIXEL_WIDTH)) dut (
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
    #10;
    rst_i = 0;

    // Test case 1: Line complete with read
    test_line_complete(0, 0, 10, 10, 1);

    // Test case 2: Line complete without read
    test_line_complete(0, 0, -10, -10, 0);

    // If all tests pass
    $display("PASS: [REQ_RASTER_DONE]");
    $finish;
  end

  // Task to test line completion
  task test_line_complete(
    input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
    input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
    input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
    input signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1,
    input bit read_enable
  );
    integer i;
    begin
      // Initialize inputs
      pixel0_x_i = x0;
      pixel0_y_i = y0;
      pixel1_x_i = x1;
      pixel1_y_i = y1;
      draw_line_i = 1;

      // Wait for the line to be drawn
      @(posedge clk_i);
      draw_line_i = 0;

      // Wait for the busy signal to go high
      wait(busy_o);

      // Read pixels until the line is complete
      for (i = 0; i < 10; i++) begin
        if (read_enable) begin
          read_pixel_i = 1;
          @(posedge clk_i);
          read_pixel_i = 0;
        end
        @(posedge clk_i);
      end

      // Wait for the raster state to complete
      wait(busy_o == 0);

      // Introduce a small delay to ensure valid_o is updated
      @(posedge clk_i);

      // Check if valid_o is low after completion
      if (valid_o) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be low after completion with read.");
      end

      // Check if the module is ready for new input
      if (busy_o) begin
        $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be low after completion.");
      end
    end
  endtask

endmodule
