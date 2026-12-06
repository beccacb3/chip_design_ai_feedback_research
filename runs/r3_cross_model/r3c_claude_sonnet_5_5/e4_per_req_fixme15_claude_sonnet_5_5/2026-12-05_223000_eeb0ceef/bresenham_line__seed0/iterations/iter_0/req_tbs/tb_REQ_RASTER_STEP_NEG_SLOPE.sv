module tb_REQ_RASTER_STEP_NEG_SLOPE;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, xmaj, valid;
  wire signed [15:0] maj, mnr;

  bresenham_line dut(.clk_i(clk), .rst_i(rst), .pixel0_x_i(x0), .pixel0_y_i(y0),
    .pixel1_x_i(x1), .pixel1_y_i(y1), .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(maj), .minor_o(mnr), .valid_o(valid));

  always #5 clk = ~clk;

  integer cnt, tmo, dec, nodec;
  integer pm, pn, dm, dn;
  integer mn_first, mj_first;

  task fail(input [255:0] s);
    begin
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %0s", s);
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input integer expx, input integer want_dec, input integer want_nodec);
    integer n, adx, ady, expcnt, k, ideal, diff, dmaj;
    begin
      adx = (bx > ax) ? bx - ax : ax - bx;
      ady = (by > ay) ? by - ay : ay - by;
      expcnt = ((adx > ady) ? adx : ady) + 1;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      rd = 1;
      cnt = 0; dec = 0; nodec = 0; tmo = 0;
      pm = 0; pn = 0;
      dmaj = 0;
      while (tmo < 2000 && !(cnt > 0 && !busy)) begin
        @(posedge clk);
        #1;
        tmo = tmo + 1;
        if (valid) begin
          if (cnt == 0) begin
            mj_first = maj; mn_first = mnr;
          end else begin
            dm = maj - pm; dn = mnr - pn;
            if (xmaj) begin
              if (dm != 1) fail("x-major major must increment");
            end else begin
              if (dm != -1) fail("y-major major must decrement");
            end
            if (dn == -1) dec = dec + 1;
            else if (dn == 0) nodec = nodec + 1;
            else fail("minor step must be 0 or -1");
          end
          if (xmaj !== (expx != 0)) fail("x_major_o wrong");
          // ideal line check (relative to first pixel)
          k = cnt;
          if (xmaj) ideal = (-ady * k) ; else ideal = (-adx * k);
          // minor offset*major span vs ideal, tolerance 1 pixel
          diff = (mnr - mn_first) * ((xmaj) ? adx : ady) - ideal;
          if (diff > ((xmaj) ? adx : ady) || diff < -((xmaj) ? adx : ady))
            fail("pixel deviates from ideal line");
          pm = maj; pn = mnr;
          cnt = cnt + 1;
        end
      end
      rd = 0;
      if (tmo >= 2000) fail("timeout");
      if (cnt != expcnt) begin
        $display("cnt=%0d exp=%0d", cnt, expcnt);
        fail("pixel count mismatch");
      end
      if (dec != want_dec) begin
        $display("dec=%0d exp=%0d", dec, want_dec);
        fail("decrement-minor count mismatch");
      end
      if (nodec != want_nodec) begin
        $display("nodec=%0d exp=%0d", nodec, want_nodec);
        fail("no-decrement count mismatch");
      end
      if (pn != mn_first - ((ay > by) ? ay - by : by - ay) * 0 - 0 && 0) fail("unused");
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // x-major, diagonal: minor decrements every step
    run(0, 10, 10, 0, 1, 10, 0);
    // x-major, half slope: mixed
    run(0, 5, 10, 0, 1, 5, 5);
    // x-major, shallow: mostly no dec
    run(0, 3, 10, 2, 1, 1, 9);
    // y-major, vertical-ish diag
    run(0, 10, 5, 0, 0, 5, 5);
    run(0, 10, 3, 0, 0, 3, 7);
    // y-major steep, full diag in y
    run(0, 4, 4, 0, 1, 4, 0);
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule
