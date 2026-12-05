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

  integer cnt_r, xm_r, firstmaj_r, firstmin_r, lastmaj_r, lastmin_r;
  integer sum_maj_r, sum_min_r;

  task fail(input [511:0] msg);
    $fatal(1, "FAIL: [REQ_WAIT_STATE] %0s", msg);
  endtask

  task run(input integer x0, input integer y0, input integer x1, input integer y1,
           input integer chk_axis);
    integer cnt, t, ax, ay, len, expmaj, prev, cm, cn;
    integer lo_maj, hi_maj, lo_min, hi_min, xm;
    integer s_maj, s_min;
    begin
      ax = (x1 > x0) ? x1 - x0 : x0 - x1;
      ay = (y1 > y0) ? y1 - y0 : y0 - y1;
      expmaj = (ax >= ay) ? 1 : 0;
      if (expmaj) begin
        len = ax;
        lo_maj = (x0 < x1) ? x0 : x1; hi_maj = (x0 < x1) ? x1 : x0;
        lo_min = (y0 < y1) ? y0 : y1; hi_min = (y0 < y1) ? y1 : y0;
      end else begin
        len = ay;
        lo_maj = (y0 < y1) ? y0 : y1; hi_maj = (y0 < y1) ? y1 : y0;
        lo_min = (x0 < x1) ? x0 : x1; hi_min = (x0 < x1) ? x1 : x0;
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
      cnt = 0; t = 0; prev = -100000; xm = -1;
      s_maj = 0; s_min = 0;
      while (t < 2000 && (busy === 1'b1 || valid === 1'b1)) begin
        if (valid === 1'b1) begin
          cm = maj; cn = min;
          if (cnt == 0) begin
            xm = (xmaj === 1'b1) ? 1 : 0;
            firstmaj_r = cm; firstmin_r = cn;
            if (xmaj !== 1'b0 && xmaj !== 1'b1) fail("x_major_o unknown");
          end else if (chk_axis && (xmaj !== (xm ? 1'b1 : 1'b0)))
            fail("x_major_o changed during line");
          if (chk_axis && xm != expmaj) fail("x_major_o wrong");
          if (cm < lo_maj - 1 || cm > hi_maj + 1) fail("major out of endpoint range");
          if (cn < lo_min - 1 || cn > hi_min + 1) fail("minor out of endpoint range");
          if (cm < prev) fail("major decreased (endpoint ordering wrong)");
          prev = cm;
          lastmaj_r = cm; lastmin_r = cn;
          s_maj = s_maj + cm; s_min = s_min + cn;
          cnt = cnt + 1;
        end
        @(negedge clk);
        t = t + 1;
      end
      if (t >= 2000) fail("timeout");
      if (cnt == 0) fail("no valid pixels");
      if (cnt > len + 2) fail("too many pixels");
      if (len == 0 && (lastmaj_r != lo_maj || lastmin_r != lo_min))
        fail("single point wrong");
      cnt_r = cnt; xm_r = xm; sum_maj_r = s_maj; sum_min_r = s_min;
      rd = 0;
      @(negedge clk);
      if (busy !== 1'b0) fail("busy not low after done");
      if (valid !== 1'b0) fail("valid not low after done");
    end
  endtask

  // run line and its reversed twin; results must match
  task pair(input integer x0, input integer y0, input integer x1, input integer y1,
            input integer chk);
    integer c, x, sm, sn;
    begin
      run(x0, y0, x1, y1, chk);
      c = cnt_r; x = xm_r; sm = sum_maj_r; sn = sum_min_r;
      run(x1, y1, x0, y0, chk);
      if (chk && x != xm_r) fail("x_major_o differs for reversed endpoints");
      if (c != cnt_r) fail("pixel count differs for reversed endpoints");
      if (sm != sum_maj_r) fail("major pixels differ for reversed endpoints");
    end
  endtask

  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    pair(2, 3, 10, 6, 1);   // x normal/reversed
    pair(3, 2, 6, 10, 1);   // y normal/reversed
    pair(1, 5, 9, 5, 1);    // horizontal
    pair(4, 1, 4, 9, 1);    // vertical
    pair(5, 5, 5, 5, 0);    // single point
    pair(2, 9, 10, 3, 1);   // negative slope x major
    pair(9, 2, 3, 10, 1);   // negative slope y major
    $display("PASS: [REQ_WAIT_STATE]");
    $finish;
  end
endmodule
