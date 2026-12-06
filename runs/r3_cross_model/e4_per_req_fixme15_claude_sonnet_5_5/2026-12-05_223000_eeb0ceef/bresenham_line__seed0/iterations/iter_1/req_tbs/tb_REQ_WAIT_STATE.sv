module tb_REQ_WAIT_STATE;
  reg clk = 0;
  reg rst = 1;
  reg signed [15:-16] p0x, p0y, p1x, p1y;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] maj, min;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(maj), .minor_o(min), .valid_o(valid));

  always #5 clk = ~clk;

  task fail(input [511:0] msg);
    $fatal(1, "FAIL: [REQ_WAIT_STATE] %0s", msg);
  endtask

  // chk_axis=0 skips the x_major_o check (single point / tie cases)
  task run(input integer x0, input integer y0, input integer x1, input integer y1,
           input integer chk_axis);
    integer cnt, t, ax, ay, len, expmaj;
    integer fmaj, fmin, lmaj, lmin;
    integer ex_fmaj, ex_fmin, ex_lmaj, ex_lmin;
    reg xm_first;
    begin
      ax = (x1 > x0) ? x1 - x0 : x0 - x1;
      ay = (y1 > y0) ? y1 - y0 : y0 - y1;
      expmaj = (ax >= ay) ? 1 : 0;
      if (expmaj) begin
        len = ax;
        if (x0 <= x1) begin ex_fmaj = x0; ex_fmin = y0; ex_lmaj = x1; ex_lmin = y1; end
        else begin ex_fmaj = x1; ex_fmin = y1; ex_lmaj = x0; ex_lmin = y0; end
      end else begin
        len = ay;
        if (y0 <= y1) begin ex_fmaj = y0; ex_fmin = x0; ex_lmaj = y1; ex_lmin = x1; end
        else begin ex_fmaj = y1; ex_fmin = x1; ex_lmaj = y0; ex_lmin = x0; end
      end
      @(negedge clk);
      if (busy !== 1'b0) fail("busy not low in wait");
      if (valid !== 1'b0) fail("valid not low in wait");
      p0x = x0 <<< 16; p0y = y0 <<< 16; p1x = x1 <<< 16; p1y = y1 <<< 16;
      repeat (3) begin
        @(negedge clk);
        if (busy !== 1'b0 || valid !== 1'b0) fail("not idle without draw_line");
      end
      rd = 1;
      draw = 1;
      @(negedge clk);
      draw = 0;
      if (busy !== 1'b1) fail("busy not high after draw");
      if (valid !== 1'b0) fail("valid not cleared after draw");
      cnt = 0; t = 0; xm_first = 1'bx;
      while (t < 2000 && (busy === 1'b1 || valid === 1'b1)) begin
        if (valid === 1'b1) begin
          if (cnt == 0) begin
            fmaj = maj; fmin = min; xm_first = xmaj;
            if (chk_axis && xmaj !== (expmaj ? 1'b1 : 1'b0)) fail("x_major_o wrong during line");
          end else if (chk_axis && xmaj !== xm_first) fail("x_major_o changed during line");
          lmaj = maj; lmin = min;
          cnt = cnt + 1;
        end
        @(negedge clk);
        t = t + 1;
      end
      if (t >= 2000) fail("timeout");
      if (cnt == 0) fail("no valid pixels");
      if (fmaj != ex_fmaj || fmin != ex_fmin) fail("first pixel wrong");
      if (lmaj != ex_lmaj || lmin != ex_lmin) fail("last pixel wrong");
      if (cnt != len + 1) fail("pixel count wrong");
      rd = 0;
      @(negedge clk);
      if (busy !== 1'b0) fail("busy not low after done");
      if (valid !== 1'b0) fail("valid not low after done");
    end
  endtask

  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    run(2, 3, 10, 6, 1);    // x_normal
    run(10, 6, 2, 3, 1);    // x_reversed
    run(3, 2, 6, 10, 1);    // y_normal
    run(6, 10, 3, 2, 1);    // y_reversed
    run(1, 5, 9, 5, 1);     // horizontal
    run(4, 1, 4, 9, 1);     // vertical
    run(5, 5, 5, 5, 0);     // single point
    run(2, 9, 8, 3, 0);     // negative slope, tie in axes (axis unchecked)
    run(2, 9, 10, 3, 1);    // negative slope, x major
    run(9, 2, 3, 10, 1);    // negative slope, y major, reversed
    $display("PASS: [REQ_WAIT_STATE]");
    $finish;
  end
endmodule
