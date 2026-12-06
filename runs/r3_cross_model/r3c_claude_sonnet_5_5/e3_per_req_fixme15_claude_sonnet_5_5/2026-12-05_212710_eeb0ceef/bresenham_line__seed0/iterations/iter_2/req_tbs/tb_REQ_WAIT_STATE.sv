module tb_REQ_WAIT_STATE;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] p0x, p0y, p1x, p1y;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  // strict: clear x-major / y-major with distinct endpoints on the major axis
  // vertical/single: range-only checks
  task automatic run(input integer x0, input integer y0, input integer x1, input integer y1);
    integer ax, ay, i, lo, hi, cnt;
    integer exp_major, exp_minor;
    reg expx, got, strict;
    begin
      ax = (x1 > x0) ? x1 - x0 : x0 - x1;
      ay = (y1 > y0) ? y1 - y0 : y0 - y1;
      expx = (ax >= ay);
      strict = (ax != ay) && (ax != 0) && (ay != 0);
      p0x = x0 <<< 16; p0y = y0 <<< 16; p1x = x1 <<< 16; p1y = y1 <<< 16;
      rd = 0;
      @(negedge clk);
      draw = 1;
      @(negedge clk);
      draw = 0;
      if (busy !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy not high after draw_line_i");
      if (valid !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid not cleared after draw_line_i");
      if (ax > ay) begin
        exp_major = (x0 < x1) ? x0 : x1;
        exp_minor = (x0 < x1) ? y0 : y1;
        lo = exp_major; hi = (x0 < x1) ? x1 : x0;
      end else begin
        exp_major = (y0 < y1) ? y0 : y1;
        exp_minor = (y0 < y1) ? x0 : x1;
        lo = exp_major; hi = (y0 < y1) ? y1 : y0;
      end
      got = 0;
      for (i = 0; i < 80 && !got; i = i + 1) begin
        if (valid === 1'b1) begin
          got = 1;
          if (busy !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy low while drawing");
          if (strict) begin
            if (xmaj !== expx)
              $fatal(1, "FAIL: [REQ_WAIT_STATE] x_major_o wrong got %0b exp %0b", xmaj, expx);
            if (major !== exp_major[15:0])
              $fatal(1, "FAIL: [REQ_WAIT_STATE] first major wrong got %0d exp %0d (%0d,%0d)->(%0d,%0d)", major, exp_major, x0, y0, x1, y1);
            if (minor !== exp_minor[15:0])
              $fatal(1, "FAIL: [REQ_WAIT_STATE] first minor wrong got %0d exp %0d (%0d,%0d)->(%0d,%0d)", minor, exp_minor, x0, y0, x1, y1);
          end else if (ax == 0 && ay != 0) begin
            if (xmaj !== 1'b0)
              $fatal(1, "FAIL: [REQ_WAIT_STATE] vertical line should be y-major");
            if (minor !== x0[15:0])
              $fatal(1, "FAIL: [REQ_WAIT_STATE] vertical minor wrong got %0d exp %0d", minor, x0);
            if (major < lo || major > hi)
              $fatal(1, "FAIL: [REQ_WAIT_STATE] vertical first major %0d out of range", major);
          end else if (ay == 0 && ax != 0) begin
            if (xmaj !== 1'b1)
              $fatal(1, "FAIL: [REQ_WAIT_STATE] horizontal line should be x-major");
            if (major !== exp_major[15:0] || minor !== y0[15:0])
              $fatal(1, "FAIL: [REQ_WAIT_STATE] horizontal first pixel wrong %0d,%0d", major, minor);
          end
        end else begin
          if (i >= 20) rd = 1;
          @(negedge clk);
        end
      end
      if (!got) $fatal(1, "FAIL: [REQ_WAIT_STATE] no valid pixel produced");
      // drain; valid pixels must stay within range
      rd = 1;
      cnt = 0;
      for (i = 0; i < 400 && busy === 1'b1; i = i + 1) begin
        @(negedge clk);
        if (valid === 1'b1 && ax != ay) begin
          if (major < lo || major > hi)
            $fatal(1, "FAIL: [REQ_WAIT_STATE] major %0d out of range [%0d,%0d]", major, lo, hi);
          cnt = cnt + 1;
        end
      end
      if (busy !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy never returned low");
      rd = 0;
      repeat (2) @(negedge clk);
      if (busy !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy high while idle after line");
    end
  endtask

  integer k;
  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    for (k = 0; k < 8; k = k + 1) begin
      if (busy !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy high while idle");
      if (valid !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_STATE] valid high while idle");
      @(negedge clk);
    end
    run(2, 3, 10, 5);     // x_normal
    run(10, 5, 2, 3);     // x_reversed
    run(3, 2, 5, 10);     // y_normal
    run(5, 10, 3, 2);     // y_reversed
    run(1, 4, 9, 4);      // horizontal
    run(9, 4, 1, 4);
    run(6, 1, 6, 8);      // vertical
    run(6, 8, 6, 1);
    run(4, 4, 4, 4);      // single point
    run(-6, -3, 4, 5);
    run(4, 5, -6, -3);
    $display("PASS: [REQ_WAIT_STATE]");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_WAIT_STATE] global timeout");
  end
endmodule
