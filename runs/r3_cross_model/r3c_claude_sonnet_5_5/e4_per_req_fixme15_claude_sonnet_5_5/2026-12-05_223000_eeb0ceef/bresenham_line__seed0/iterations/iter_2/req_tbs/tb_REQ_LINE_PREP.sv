module tb_REQ_LINE_PREP;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, valid, xm;
  wire signed [15:0] maj, min_;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(min_), .valid_o(valid));

  always #5 clk = ~clk;

  function integer iabs(input integer v);
    iabs = (v < 0) ? -v : v;
  endfunction

  function integer imin(input integer a, input integer b);
    imin = (a < b) ? a : b;
  endfunction

  function integer imax(input integer a, input integer b);
    imax = (a > b) ? a : b;
  endfunction

  // Spec: X major iff |dx| > |dy|, otherwise Y major
  function bit exp_xmajor(input integer ax, input integer ay, input integer bx, input integer by);
    exp_xmajor = (iabs(bx - ax) > iabs(by - ay));
  endfunction

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input bit require_pix);
    integer t, npix, mj_lo, mj_hi, mn_lo, mn_hi;
    integer seen_mj_lo, seen_mj_hi, seen_mn_lo, seen_mn_hi;
    integer p0j, p0n, p1j, p1n;
    reg seen_busy;
    bit exp_xm;
    begin
      exp_xm = exp_xmajor(ax, ay, bx, by);
      if (exp_xm) begin
        mj_lo = imin(ax, bx); mj_hi = imax(ax, bx);
        mn_lo = imin(ay, by); mn_hi = imax(ay, by);
        p0j = ax; p0n = ay; p1j = bx; p1n = by;
      end else begin
        mj_lo = imin(ay, by); mj_hi = imax(ay, by);
        mn_lo = imin(ax, bx); mn_hi = imax(ax, bx);
        p0j = ay; p0n = ax; p1j = by; p1n = bx;
      end
      seen_mj_lo = 100000; seen_mj_hi = -100000;
      seen_mn_lo = 100000; seen_mn_hi = -100000;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1; rd = 1;
      @(negedge clk);
      draw = 0;
      t = 0; npix = 0; seen_busy = 0;
      while (t < 3000 && !(seen_busy && !busy)) begin
        @(posedge clk);
        #1;
        if (busy) begin
          seen_busy = 1;
          if (valid) begin
            if (xm !== exp_xm)
              $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o wrong for (%0d,%0d)-(%0d,%0d) exp %0d got %b",
                     ax, ay, bx, by, exp_xm, xm);
            if (^maj === 1'bx || ^min_ === 1'bx)
              $fatal(1, "FAIL: [REQ_LINE_PREP] X on pixel outputs for (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
            if (maj < mj_lo || maj > mj_hi)
              $fatal(1, "FAIL: [REQ_LINE_PREP] major_o %0d out of [%0d,%0d] for (%0d,%0d)-(%0d,%0d)",
                     maj, mj_lo, mj_hi, ax, ay, bx, by);
            if (min_ < mn_lo || min_ > mn_hi)
              $fatal(1, "FAIL: [REQ_LINE_PREP] minor_o %0d out of [%0d,%0d] for (%0d,%0d)-(%0d,%0d)",
                     min_, mn_lo, mn_hi, ax, ay, bx, by);
            if (npix == 0 &&
                !((maj == p0j && min_ == p0n) || (maj == p1j && min_ == p1n)))
              $fatal(1, "FAIL: [REQ_LINE_PREP] first pixel (%0d,%0d) is not an endpoint for (%0d,%0d)-(%0d,%0d)",
                     maj, min_, ax, ay, bx, by);
            if (maj < seen_mj_lo) seen_mj_lo = maj;
            if (maj > seen_mj_hi) seen_mj_hi = maj;
            if (min_ < seen_mn_lo) seen_mn_lo = min_;
            if (min_ > seen_mn_hi) seen_mn_hi = min_;
            npix = npix + 1;
          end
        end
        t = t + 1;
      end
      if (!seen_busy)
        $fatal(1, "FAIL: [REQ_LINE_PREP] busy_o never asserted");
      if (t >= 3000)
        $fatal(1, "FAIL: [REQ_LINE_PREP] timeout, busy stuck");
      if (require_pix && npix == 0)
        $fatal(1, "FAIL: [REQ_LINE_PREP] no valid pixel observed for (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by);
      if (require_pix) begin
        if (seen_mj_lo != mj_lo || seen_mj_hi != mj_hi)
          $fatal(1, "FAIL: [REQ_LINE_PREP] major span [%0d,%0d] expected [%0d,%0d] for (%0d,%0d)-(%0d,%0d)",
                 seen_mj_lo, seen_mj_hi, mj_lo, mj_hi, ax, ay, bx, by);
        if (seen_mn_lo != mn_lo || seen_mn_hi != mn_hi)
          $fatal(1, "FAIL: [REQ_LINE_PREP] minor span [%0d,%0d] expected [%0d,%0d] for (%0d,%0d)-(%0d,%0d)",
                 seen_mn_lo, seen_mn_hi, mn_lo, mn_hi, ax, ay, bx, by);
      end
      rd = 0;
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // x major
    run(0, 0, 10, 3, 1);
    run(2, 5, 20, 7, 1);
    run(10, 3, 0, 0, 1);
    run(0, 10, 12, 0, 1);
    run(12, 0, 0, 10, 1);
    run(0, 0, 10, 0, 1);
    run(0, 0, 11, 10, 1);
    // y major
    run(0, 0, 3, 10, 1);
    run(5, 2, 7, 20, 1);
    run(3, 10, 0, 0, 1);
    run(0, 0, 0, 10, 1);
    run(0, 0, 10, 11, 1);
    run(10, 12, 0, 0, 1);
    // equal axes -> Y major
    run(0, 0, 5, 5, 1);
    run(5, 5, 0, 0, 1);
    run(0, 5, 5, 0, 1);
    run(2, 2, 10, 10, 1);
    // negative coordinates (pixels may be off-screen; not required)
    run(-8, -3, 4, 2, 0);
    run(-3, -8, 2, 4, 0);
    run(-5, -5, 5, 5, 0);

    $display("PASS: [REQ_LINE_PREP]");
    $finish;
  end
endmodule
