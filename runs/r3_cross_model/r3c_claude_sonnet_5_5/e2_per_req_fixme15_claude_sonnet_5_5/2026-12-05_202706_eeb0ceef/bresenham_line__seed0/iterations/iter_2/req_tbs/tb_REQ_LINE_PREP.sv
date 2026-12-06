`timescale 1ns/1ps
module tb_REQ_LINE_PREP;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0 = 0, y0 = 0, x1 = 0, y1 = 0;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  function integer iabs(input integer v);
    iabs = (v < 0) ? -v : v;
  endfunction

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input exp_xmaj);
    integer t, lo, hi, mlo, mhi, cnt, prev, dmaj, started, expcnt;
    integer lastminor, lastmajor;
    reg seen_busy;
    begin
      @(negedge clk);
      rst = 1; draw = 0; rd = 0;
      @(negedge clk); @(negedge clk);
      rst = 0;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      rd = 1;
      if (exp_xmaj) begin
        lo = (ax < bx) ? ax : bx; hi = (ax < bx) ? bx : ax;
        mlo = (ay < by) ? ay : by; mhi = (ay < by) ? by : ay;
        dmaj = iabs(bx - ax);
      end else begin
        lo = (ay < by) ? ay : by; hi = (ay < by) ? by : ay;
        mlo = (ax < bx) ? ax : bx; mhi = (ax < bx) ? bx : ax;
        dmaj = iabs(by - ay);
      end
      expcnt = dmaj + 1;
      cnt = 0; t = 0; seen_busy = 0; started = 0; prev = 0;
      lastminor = 0; lastmajor = 0;
      // wait for busy to rise, then drop
      while (t < 2000 && !(seen_busy && busy !== 1'b1)) begin
        if (busy === 1'b1) seen_busy = 1;
        if (valid === 1'b1) begin
          if (xmaj !== exp_xmaj)
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o wrong on valid pixel for (%0d,%0d)-(%0d,%0d): got %b exp %b",
                   ax, ay, bx, by, xmaj, exp_xmaj);
          if (major < lo || major > hi)
            $fatal(1, "FAIL: [REQ_LINE_PREP] major %0d out of range %0d..%0d for (%0d,%0d)-(%0d,%0d)",
                   major, lo, hi, ax, ay, bx, by);
          if (minor < mlo || minor > mhi)
            $fatal(1, "FAIL: [REQ_LINE_PREP] minor %0d out of range %0d..%0d for (%0d,%0d)-(%0d,%0d)",
                   minor, mlo, mhi, ax, ay, bx, by);
          if (started) begin
            if (major < prev)
              $fatal(1, "FAIL: [REQ_LINE_PREP] major not monotonic for (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
          end
          started = 1;
          prev = major;
          lastmajor = major;
          lastminor = minor;
          cnt = cnt + 1;
        end
        @(negedge clk);
        t = t + 1;
      end
      if (t >= 2000)
        $fatal(1, "FAIL: [REQ_LINE_PREP] timeout for (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
      if (!seen_busy)
        $fatal(1, "FAIL: [REQ_LINE_PREP] busy_o never asserted for (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
      if (cnt == 0)
        $fatal(1, "FAIL: [REQ_LINE_PREP] no valid pixel for (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
      // pixel count bounded by deltas (major-axis choice determines length)
      if (cnt > expcnt)
        $fatal(1, "FAIL: [REQ_LINE_PREP] too many pixels %0d > %0d for (%0d,%0d)-(%0d,%0d)",
               cnt, expcnt, ax, ay, bx, by);
      if (cnt < expcnt - 1)
        $fatal(1, "FAIL: [REQ_LINE_PREP] too few pixels %0d < %0d for (%0d,%0d)-(%0d,%0d)",
               cnt, expcnt - 1, ax, ay, bx, by);
      // last pixel major should reach the end of the major range
      if (lastmajor < hi - 1)
        $fatal(1, "FAIL: [REQ_LINE_PREP] last major %0d short of %0d for (%0d,%0d)-(%0d,%0d)",
               lastmajor, hi, ax, ay, bx, by);
      rd = 0;
      repeat (2) @(negedge clk);
    end
  endtask

  initial begin
    // x major
    run(0, 0, 10, 3, 1);
    run(10, 5, 2, 3, 1);
    run(1, 8, 9, 2, 1);
    run(-6, -2, 5, 1, 1);
    run(3, 3, 8, 3, 1);
    // y major
    run(0, 0, 3, 10, 0);
    run(4, 12, 2, 1, 0);
    run(5, 5, 5, 9, 0);
    run(-2, -7, 3, 4, 0);
    run(7, 1, 1, 2, 0);
    // equal deltas -> y major
    run(0, 0, 5, 5, 0);
    run(5, 5, 0, 0, 0);
    run(0, 5, 5, 0, 0);
    run(-3, -3, 2, 2, 0);
    $display("PASS: [REQ_LINE_PREP]");
    $finish;
  end
endmodule
