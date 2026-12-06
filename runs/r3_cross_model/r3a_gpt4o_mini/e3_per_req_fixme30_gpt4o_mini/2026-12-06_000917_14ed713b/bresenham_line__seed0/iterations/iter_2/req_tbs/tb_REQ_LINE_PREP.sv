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

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;

    // Test case 1: x_major_selected
    test_case(10, 10, 20, 15, 1); // x-major line
    // Test case 2: y_major_selected
    test_case(10, 10, 15, 20, 0); // y-major line
    // Test case 3: equal_axis_deltas
    test_case(10, 10, 20, 20, 1); // equal deltas, x-major

    $display("PASS: [REQ_LINE_PREP]");
    $finish;
  end

  // Task to run a test case
  task test_case(
    input signed [point_width-1:-subpixel_width] x0,
    input signed [point_width-1:-subpixel_width] y0,
    input signed [point_width-1:-subpixel_width] x1,
    input signed [point_width-1:-subpixel_width] y1,
    input expected_x_major
  );
    begin
      pixel0_x_i = x0;
      pixel0_y_i = y0;
      pixel1_x_i = x1;
      pixel1_y_i = y1;
      draw_line_i = 1;
      read_pixel_i = 0;

      // Wait for the next clock cycle to sample the inputs
      @(posedge clk_i);
      draw_line_i = 0;

      // Wait for the DUT to process and become busy
      wait(busy_o);
      @(posedge clk_i); // Wait for the next clock cycle

      // Wait until the DUT is no longer busy
      wait(!busy_o);
      @(posedge clk_i); // Wait for the next clock cycle

      // Check major axis determination
      if (x_major_o !== expected_x_major) begin
        $fatal(1, "FAIL: [REQ_LINE_PREP] Expected x_major_o = %0d, got %0d", expected_x_major, x_major_o);
      end

      // Check valid outputs after line preparation
      if (x_major_o) begin
        if (major_o !== (x1 > x0 ? x1 : x0) || minor_o !== (y1 > y0 ? y1 : y0)) begin
          $fatal(1, "FAIL: [REQ_LINE_PREP] Major axis X but outputs are incorrect");
        end
      end else begin
        if (major_o !== (y1 > y0 ? y1 : y0) || minor_o !== (x1 > x0 ? x1 : x0)) begin
          $fatal(1, "FAIL: [REQ_LINE_PREP] Major axis Y but outputs are incorrect");
        end
      end

      // Wait for the next state
      @(posedge clk_i);
    end
  endtask

endmodule
