module tb_REQ_LINE_PREP;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, valid, xm;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  task do_reset;
    begin
      rst = 1; draw = 0; rd = 0;
      repeat (3) @(posedge clk);
      #1 rst = 0;
      @(posedge clk); #1;
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input exp_xm);
    integer dx, dy;
    begin
      do_reset;
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(posedge clk); #1;
      draw = 0;
      repeat (5) @(posedge clk);
      #1;
      if (busy !== 1'b1)
        $fatal(1, "FAIL: [REQ_LINE_PREP] busy_o not high during line (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
      if (xm !== exp_xm)
        $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o=%b expected %b for (%0d,%0d)-(%0d,%0d)",
               xm, exp_xm, ax, ay, bx, by);
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    // x major
    run(0, 0, 10, 3, 1);
    run(0, 0, 10, 0, 1);
    run(10, 5, 0, 3, 1);
    run(2, 8, 12, 1, 1);
    run(-8, -2, 7, 4, 1);
    run(5, 5, 1, 4, 1);
    // y major
    run(0, 0, 3, 10, 0);
    run(0, 0, 0, 10, 0);
    run(5, 10, 3, 0, 0);
    run(1, 1, 2, 9, 0);
    run(-2, -8, 4, 7, 0);
    run(4, 4, 5, 0, 0);
    // equal deltas (not greater -> y major)
    run(0, 0, 5, 5, 0);
    run(0, 0, 5, -5, 0);
    run(5, 5, 0, 0, 0);
    run(-3, -3, 3, 3, 0);
    run(2, 7, 6, 3, 0);
    // x major again after equal case
    run(0, 0, 6, 5, 1);
    $display("PASS: [REQ_LINE_PREP]");
    $finish;
  end
endmodule
