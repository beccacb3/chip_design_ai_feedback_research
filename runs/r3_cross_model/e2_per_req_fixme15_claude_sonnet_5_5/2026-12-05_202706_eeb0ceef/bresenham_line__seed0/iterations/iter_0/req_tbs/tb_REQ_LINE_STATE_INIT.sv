module tb_REQ_LINE_STATE_INIT;
  reg clk = 0;
  reg rst = 1;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xm, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input integer exp_xm, input integer exp_major, input integer exp_minor,
           input integer exp_valid);
    integer i;
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      rd = 0;
      draw = 1;
      @(negedge clk);
      draw = 0;
      for (i = 0; i < 6; i = i + 1) @(negedge clk);
      if (xm !== exp_xm[0]) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o wrong");
      if (major !== exp_major[15:0]) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o init wrong");
      if (minor !== exp_minor[15:0]) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o init wrong");
      if (busy !== 1'b1) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not high");
      if (exp_valid == 1 && valid !== 1'b1) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o low for inside left pixel");
      if (exp_valid == 0 && valid !== 1'b0) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o high for outside left pixel");
      // reset to return to idle
      rst = 1;
      @(negedge clk);
      @(negedge clk);
      rst = 0;
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    // x-major, left inside
    run(2, 3, 12, 6, 1, 2, 3, 1);
    // x-major, given in reversed order
    run(12, 6, 2, 3, 1, 2, 3, 1);
    // y-major, left inside
    run(3, 2, 6, 12, 0, 2, 3, 1);
    // y-major, reversed order
    run(6, 12, 3, 2, 0, 2, 3, 1);
    // x-major, left outside
    run(-5, 4, 10, 8, 1, -5, 4, 0);
    // y-major, left outside
    run(4, -5, 8, 10, 0, -5, 4, 0);
    // x-major, negative y
    run(5, -4, 20, 3, 1, 5, -4, 0);
    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end
endmodule
