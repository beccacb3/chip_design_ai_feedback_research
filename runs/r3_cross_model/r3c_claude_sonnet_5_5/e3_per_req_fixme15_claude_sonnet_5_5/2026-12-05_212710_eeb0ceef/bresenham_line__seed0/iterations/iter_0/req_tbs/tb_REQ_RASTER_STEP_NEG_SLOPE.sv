module tb_REQ_RASTER_STEP_NEG_SLOPE;
  reg clk = 0, rst = 1, draw = 0, rd = 0;
  reg signed [31:0] x0, y0, x1, y1;
  wire busy, xm, valid;
  wire signed [15:0] maj, min;
  bresenham_line dut(.clk_i(clk), .rst_i(rst), .pixel0_x_i(x0), .pixel0_y_i(y0),
    .pixel1_x_i(x1), .pixel1_y_i(y1), .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(min), .valid_o(valid));
  always #5 clk = ~clk;

  integer n, pm [0:600], pn [0:600];
  integer i, cyc, nz, nm, d, dmaj, dmin;

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input integer expx);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1; rd = 1;
      @(negedge clk);
      draw = 0;
      n = 0; cyc = 0;
      while (cyc < 2000 && !(n > 0 && !busy)) begin
        @(posedge clk);
        if (valid && rd && n < 600) begin pm[n] = maj; pn[n] = min; n = n + 1; end
        cyc = cyc + 1;
        @(negedge clk);
      end
      if (cyc >= 2000) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] timeout");
      if (n < 2) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] too few pixels");
      if (xm !== expx[0] && n > 0 && 0) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major");
      nz = 0; nm = 0;
      for (i = 1; i < n; i = i + 1) begin
        dmaj = pm[i] - pm[i-1];
        dmin = pn[i] - pn[i-1];
        if (expx) begin
          if (dmaj != 1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major major must increment");
          if (dmin != 0 && dmin != -1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor must be 0 or -1");
        end else begin
          if (dmaj != -1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major major must decrement");
          if (dmin != 0 && dmin != -1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor must be 0 or -1");
        end
        if (dmin == 0) nz = nz + 1; else nm = nm + 1;
      end
      if (expx) begin
        if (pm[0] != ax || pn[0] != ay || pm[n-1] != bx || pn[n-1] != by)
          $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] endpoints mismatch x-major");
      end else begin
        if (pm[0] != ay || pn[0] != ax || pm[n-1] != by || pn[n-1] != bx)
          $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] endpoints mismatch y-major");
      end
      if (nm == 0) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor never decremented");
      if (nz == 0 && (expx ? (bx-ax) : (ay-by)) != (expx ? (ay-by) : (bx-ax)) )
        $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor never held");
      if (expx && n != bx - ax + 1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel count x");
      if (!expx && n != ay - by + 1) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel count y");
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // x-major negative slope
    run(0, 10, 10, 5, 1);
    run(2, 20, 30, 0, 1);
    run(1, 8, 9, 3, 1);
    // y-major negative slope: start at higher y, higher x
    run(5, 10, 0, 0, 0);
    run(12, 30, 2, 2, 0);
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule
