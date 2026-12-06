module tb_REQ_RASTER_STEP_POS_SLOPE;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] timeout");
  end

  integer total_inc, total_noinc;

  // Check pixel stream against structural properties and ideal rounded line
  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer dx, dy, dmaj, dmin, em, en, cnt, exp_xmaj, cyc;
    integer pm, pn, dev, incs, noincs;
    reg started;
    begin
      dx = bx - ax; dy = by - ay;
      exp_xmaj = (dx >= dy);
      dmaj = exp_xmaj ? dx : dy;
      dmin = exp_xmaj ? dy : dx;
      em = exp_xmaj ? ax : ay;
      en = exp_xmaj ? ay : ax;
      cnt = 0; cyc = 0; started = 0; incs = 0; noincs = 0; pm = 0; pn = 0;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1; rd = 1;
      @(negedge clk);
      draw = 0;
      while (cyc < 2000 && !(started && !busy)) begin
        @(posedge clk);
        #1;
        if (busy) started = 1;
        if (valid && busy) begin
          if (xmaj !== exp_xmaj[0])
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o wrong");
          if (cnt > dmaj)
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] too many pixels");
          if (^{major, minor} === 1'bx)
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] X on outputs");
          if (cnt == 0) begin
            if (major !== em[15:0] || minor !== en[15:0])
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] start pixel got (%0d,%0d) exp (%0d,%0d)",
                     major, minor, em, en);
          end else begin
            if (major != pm + 1)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major not incremented by 1: %0d after %0d (line %0d,%0d-%0d,%0d)",
                     major, pm, ax, ay, bx, by);
            if (minor == pn) noincs = noincs + 1;
            else if (minor == pn + 1) incs = incs + 1;
            else
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor step invalid: %0d after %0d (line %0d,%0d-%0d,%0d)",
                     minor, pn, ax, ay, bx, by);
          end
          // ideal line: minor offset within half a pixel of dmin*k/dmaj
          dev = (minor - en) * dmaj - dmin * cnt;
          if (dev < 0) dev = -dev;
          if (2*dev > dmaj)
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel %0d (%0d,%0d) deviates from line (%0d,%0d)-(%0d,%0d)",
                   cnt, major, minor, ax, ay, bx, by);
          pm = major; pn = minor;
          cnt = cnt + 1;
        end
        cyc = cyc + 1;
      end
      if (cyc >= 2000)
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] never finished");
      if (cnt != dmaj + 1)
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel count %0d exp %0d", cnt, dmaj+1);
      if (pm != (em + dmaj))
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] final major %0d exp %0d", pm, em + dmaj);
      if (pn != (en + dmin))
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] final minor %0d exp %0d", pn, en + dmin);
      if (incs != dmin)
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor inc count %0d exp %0d", incs, dmin);
      total_inc = total_inc + incs;
      total_noinc = total_noinc + noincs;
      rd = 0;
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    total_inc = 0; total_noinc = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    run(0, 0, 10, 4);   // x-major, mixed inc/no-inc
    run(0, 0, 4, 10);   // y-major
    run(2, 3, 12, 13);  // diagonal, always inc
    run(1, 1, 9, 2);    // mostly no inc
    run(5, 5, 8, 15);   // y-major
    run(0, 0, 7, 0);    // flat, never inc
    run(3, 2, 20, 12);  // x-major, mixed
    run(2, 4, 9, 22);   // y-major, mixed
    if (total_inc == 0)
      $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] no minor increment observed");
    if (total_noinc == 0)
      $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] no non-increment observed");
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    $finish;
  end
endmodule
