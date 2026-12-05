module tb_REQ_LINE_STATE_INIT;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor),
    .valid_o(valid));

  always #5 clk = ~clk;

  task run(input integer ax0, input integer ay0, input integer ax1, input integer ay1,
           input exp_xmaj, input integer exp_major, input integer exp_minor,
           input exp_valid);
    integer i;
    begin
      @(negedge clk);
      x0 = ax0 <<< 16; y0 = ay0 <<< 16;
      x1 = ax1 <<< 16; y1 = ay1 <<< 16;
      rd = 0;
      draw = 1;
      @(negedge clk);
      draw = 0;
      for (i = 0; i < 6; i = i + 1) @(negedge clk);
      if (busy !== 1'b1) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not high");
      if (xmaj !== exp_xmaj) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o wrong");
      if (major !== exp_major[15:0]) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o wrong got %0d exp %0d", major, exp_major);
      if (minor !== exp_minor[15:0]) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o wrong got %0d exp %0d", minor, exp_minor);
      if (valid !== exp_valid) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o wrong got %0b exp %0b", valid, exp_valid);
      // reset to return to idle
      rst = 1;
      @(negedge clk);
      @(negedge clk);
      rst = 0;
      @(negedge clk);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // x major, left inside
    run(10, 20, 50, 30, 1, 10, 20, 1);
    // x major, left given as point1 (reordered)
    run(50, 30, 10, 20, 1, 10, 20, 1);
    // y major, left(bottom) inside
    run(20, 10, 30, 50, 0, 10, 20, 1);
    // y major, reordered
    run(30, 50, 20, 10, 0, 10, 20, 1);
    // x major, left outside
    run(-10, 5, 30, 10, 1, -10, 5, 0);
    // y major, left outside
    run(5, -10, 10, 30, 0, -10, 5, 0);
    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end
endmodule
