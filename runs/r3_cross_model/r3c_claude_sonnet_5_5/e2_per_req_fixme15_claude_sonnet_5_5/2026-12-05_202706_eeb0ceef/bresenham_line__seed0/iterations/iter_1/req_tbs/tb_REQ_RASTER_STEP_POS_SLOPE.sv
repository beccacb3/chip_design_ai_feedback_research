module tb_REQ_RASTER_STEP_POS_SLOPE;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] p0x, p0y, p1x, p1y;
  reg draw, rd;
  wire busy, xm, valid;
  wire signed [15:0] maj, min;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(min), .valid_o(valid));

  always #5 clk = ~clk;

  // Positive-slope line, strictly dominant axis (no |dx|==|dy| tie)
  task run_line(input integer x0, input integer y0, input integer x1, input integer y1);
    integer dx, dy, dM, dm, cnt, cyc, prev, incs, m0, n0, m1, n1, d, lo, tail, w;
    reg expx, first, seenbusy, fin;
    begin
      dx = (x1 >= x0) ? x1 - x0 : x0 - x1;
      dy = (y1 >= y0) ? y1 - y0 : y0 - y1;
      if (dx == dy) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] bad stimulus (tie)");
      expx = (dx > dy);
      if (expx) begin dM = dx; dm = dy; m0 = x0; n0 = y0; m1 = x1; n1 = y1; end
      else begin dM = dy; dm = dx; m0 = y0; n0 = x0; m1 = y1; n1 = x1; end

      // wait for idle
      w = 0;
      while (busy !== 1'b0 && w < 2000) begin @(negedge clk); w = w + 1; end
      if (busy !== 1'b0) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] busy stuck high before draw");

      @(negedge clk);
      p0x = x0 <<< 16; p0y = y0 <<< 16; p1x = x1 <<< 16; p1y = y1 <<< 16;
      draw = 1; rd = 1;
      @(negedge clk);
      draw = 0;
      cnt = 0; cyc = 0; incs = 0; first = 1; prev = 0;
      seenbusy = 0; tail = 0; fin = 0;
      while (!fin) begin
        @(posedge clk); #1;
        cyc = cyc + 1;
        if (cyc > 3000) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] timeout");
        if (busy === 1'b1) seenbusy = 1;
        if (valid === 1'b1) begin
          if (!seenbusy) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] valid without busy");
          if (xm !== expx)
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o wrong");
          if (first) begin
            if (maj !== m0 || min !== n0)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] first pixel wrong");
            first = 0;
          end else begin
            if (maj !== m0 + cnt)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major not incrementing by 1");
            d = min - prev;
            if (d != 0 && d != 1)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor step not 0/1");
            incs = incs + d;
          end
          lo = (cnt * dm) / dM;
          if ((min - n0) < lo - 1 || (min - n0) > lo + 1)
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor deviates from ideal line");
          prev = min;
          cnt = cnt + 1;
          if (cnt == dM + 1) begin
            if (maj !== m1 || min !== n1)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] last pixel wrong");
          end
          if (cnt > dM + 1)
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] too many pixels");
        end
        if (seenbusy && busy === 1'b0) begin
          tail = tail + 1;
          if (tail >= 3) fin = 1;
        end
      end
      if (cnt != dM + 1)
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel count %0d expected %0d", cnt, dM + 1);
      if (incs != dm)
        $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor increments %0d expected %0d", incs, dm);
      rd = 0;
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    run_line(0, 0, 10, 3);   // x-major, inc and no-inc
    run_line(2, 3, 12, 4);   // x-major, mostly no-inc
    run_line(0, 0, 9, 8);    // x-major, nearly diagonal
    run_line(0, 0, 3, 10);   // y-major
    run_line(5, 2, 7, 12);   // y-major steep
    run_line(0, 0, 9, 1);    // x-major, few incs
    run_line(0, 0, 1, 7);    // y-major, few incs
    run_line(3, 0, 11, 9);   // y-major nearly diagonal
    run_line(10, 10, 30, 25);
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    $finish;
  end
endmodule
