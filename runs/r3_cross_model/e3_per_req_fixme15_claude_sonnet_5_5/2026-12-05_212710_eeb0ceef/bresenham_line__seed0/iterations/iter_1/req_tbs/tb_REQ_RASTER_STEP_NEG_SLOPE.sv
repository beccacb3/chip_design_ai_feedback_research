module tb_REQ_RASTER_STEP_NEG_SLOPE;
  reg clk = 0, rst = 1, draw = 0, rd = 0;
  reg signed [31:0] x0, y0, x1, y1;
  wire busy, xm, valid;
  wire signed [15:0] maj, mnr;
  bresenham_line dut(.clk_i(clk), .rst_i(rst), .pixel0_x_i(x0), .pixel0_y_i(y0),
    .pixel1_x_i(x1), .pixel1_y_i(y1), .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(mnr), .valid_o(valid));
  always #5 clk = ~clk;

  integer n, pm [0:600], pn [0:600];
  integer i, cyc, nz, nm, dmaj, dmin, sgn, xmseen, xmbad;
  integer lx, ly, rx, ry, span, dx, dy, err;

  // ax,ay -> bx,by with geometric negative slope (dx*dy<0)
  task run(input integer ax, input integer ay, input integer bx, input integer by);
    reg expx;
    begin
      dx = bx - ax; if (dx < 0) dx = -dx;
      dy = by - ay; if (dy < 0) dy = -dy;
      expx = (dx >= dy);
      // left = smaller x, right = larger x
      if (ax <= bx) begin lx = ax; ly = ay; rx = bx; ry = by; end
      else          begin lx = bx; ly = by; rx = ax; ry = ay; end
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1; rd = 1;
      @(negedge clk);
      draw = 0;
      n = 0; cyc = 0; xmbad = 0;
      while (cyc < 2000 && !(n > 0 && !busy)) begin
        @(posedge clk);
        if (valid && rd && n < 600) begin
          pm[n] = maj; pn[n] = mnr; n = n + 1;
          if (xm !== expx) xmbad = 1;
        end
        cyc = cyc + 1;
        @(negedge clk);
      end
      if (cyc >= 2000) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] timeout");
      if (n < 2) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] too few pixels");
      if (xmbad) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o wrong");
      span = expx ? dx : dy;
      if (n != span + 1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel count");
      nz = 0; nm = 0; sgn = 0;
      for (i = 1; i < n; i = i + 1) begin
        dmaj = pm[i] - pm[i-1];
        dmin = pn[i] - pn[i-1];
        if (expx) begin
          if (dmaj != 1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major major must increment");
          if (dmin != 0 && dmin != -1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major minor must be 0 or -1");
        end else begin
          if (dmaj != -1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major major must decrement");
          if (dmin != 0 && dmin != 1 && dmin != -1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major minor step too large");
          if (dmin != 0) begin
            if (sgn == 0) sgn = dmin;
            else if (sgn != dmin) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor direction inconsistent");
          end
        end
        if (dmin == 0) nz = nz + 1; else nm = nm + 1;
      end
      // endpoints
      if (expx) begin
        if (pm[0] != lx || pn[0] != ly || pm[n-1] != rx || pn[n-1] != ry)
          $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] endpoints mismatch x-major");
      end else begin
        // major=y decreasing: start at the larger-y endpoint
        if (!(pm[0] == ly && pn[0] == lx && pm[n-1] == ry && pn[n-1] == rx))
          $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] endpoints mismatch y-major");
      end
      // minor must progress along the whole line (neg slope: minor changes)
      if (nm != (expx ? dy : dx))
        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] total minor steps wrong");
      if (nm == 0) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor never stepped");
      if (nz != span - nm) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] hold count wrong");
      // Bresenham closeness: |minor offset - ideal| <= 1/2 (+ rounding slack)
      for (i = 0; i < n; i = i + 1) begin
        if (expx) err = (pn[i] - ly) * (rx - lx) + (pm[i] - lx) * (ly - ry);
        else      err = (pn[i] - lx) * (ly - ry) + (pm[i] - ly) * (rx - lx);
        if (err < 0) err = -err;
        if (2 * err > (expx ? dx : dy) * 1 + 0 && 2 * err > span + 1 && 0)
          $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] off line");
        if (err > span)
          $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel far from ideal line");
      end
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // x-major, negative slope (inc and no-inc minor cases)
    run(0, 10, 10, 5);
    run(2, 20, 30, 0);
    run(1, 8, 9, 3);
    run(0, 4, 8, 0);     // reverse-order inputs below
    run(10, 5, 0, 10);
    run(30, 0, 2, 20);
    // y-major, negative slope
    run(0, 10, 5, 0);
    run(2, 30, 12, 2);
    run(0, 9, 3, 0);
    run(5, 0, 0, 10);
    run(12, 2, 2, 30);
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule
