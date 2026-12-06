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
  integer pm, pn, dm, dn, mn_first;
  integer ymaj_neg_inc, ymaj_neg_noinc, xmaj_inc, xmaj_noinc;

  task fail(input [255:0] s);
    begin
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %0s", s);
    end
  endtask

  // geometric = 1 means x-major neg slope strictly required
  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input integer is_xmaj, input integer must_neg);
    integer adx, ady, expcnt, dmajor, dminor, ideal, diff, up, down;
    begin
      adx = (bx > ax) ? bx - ax : ax - bx;
      ady = (by > ay) ? by - ay : ay - by;
      expcnt = ((adx > ady) ? adx : ady) + 1;
      dmajor = (adx > ady) ? adx : ady;
      dminor = (adx > ady) ? ady : adx;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      rd = 1;
      cnt = 0; dec = 0; nodec = 0; tmo = 0; up = 0; down = 0;
      pm = 0; pn = 0; mn_first = 0;
      while (tmo < 2000 && !(cnt > 0 && !busy)) begin
        @(posedge clk);
        #1;
        tmo = tmo + 1;
        if (valid) begin
          if (xmaj !== (is_xmaj != 0)) fail("x_major_o wrong");
          if (cnt == 0) mn_first = mnr;
          else begin
            dm = maj - pm; dn = mnr - pn;
            if (dn == -1) dec = dec + 1;
            else if (dn == 0) nodec = nodec + 1;
            else if (dn == 1) up = up + 1;
            else fail("minor step must be 0 or +-1");
            if (dn == -1 || (dn == 0 && must_neg != 0)) begin
              if (xmaj && dm != 1) fail("x-major major must increment");
              if (!xmaj && dm != -1) fail("y-major major must decrement");
            end
          end
          pm = maj; pn = mnr;
          cnt = cnt + 1;
        end
      end
      rd = 0;
      if (tmo >= 2000) fail("timeout");
      if (cnt != expcnt) fail("pixel count mismatch");
      if (up != 0 && dec != 0) fail("mixed minor directions");
      if (dec + up != dminor) fail("total minor change mismatch");
      if (dec + up + nodec != dmajor) fail("step count mismatch");
      if (must_neg != 0 && up != 0) fail("expected negative slope (minor decrement)");
      if (up == 0) begin
        // negative-slope path observed
        if (dec != dminor) fail("decrement-minor count mismatch");
        if (nodec != dmajor - dminor) fail("no-decrement count mismatch");
        if (pn - mn_first != -dminor) fail("final minor mismatch");
        if (dec > 0) begin
          if (is_xmaj != 0) xmaj_inc = xmaj_inc + 1;
          else ymaj_neg_inc = ymaj_neg_inc + 1;
        end
        if (nodec > 0) begin
          if (is_xmaj != 0) xmaj_noinc = xmaj_noinc + 1;
          else ymaj_neg_noinc = ymaj_neg_noinc + 1;
        end
      end
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    xmaj_inc = 0; xmaj_noinc = 0; ymaj_neg_inc = 0; ymaj_neg_noinc = 0;
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // x-major, negative slope (no ties)
    run(0, 10, 20, 0, 1, 1);
    run(0, 5, 10, 0, 1, 1);
    run(0, 3, 10, 1, 1, 1);
    run(0, 4, 11, 0, 1, 1);
    run(20, 0, 0, 10, 1, 1);   // reversed endpoint order
    run(0, 10, 12, 9, 1, 1);
    // y-major, both endpoint orderings
    run(0, 10, 5, 0, 0, 0);
    run(5, 0, 0, 10, 0, 0);
    run(0, 0, 5, 10, 0, 0);
    run(5, 10, 0, 0, 0, 0);
    run(0, 12, 3, 0, 0, 0);
    run(3, 0, 0, 12, 0, 0);
    run(0, 0, 3, 12, 0, 0);
    run(3, 12, 0, 0, 0, 0);
    if (xmaj_inc == 0) fail("x-major minor decrement not exercised");
    if (xmaj_noinc == 0) fail("x-major no-decrement not exercised");
    if (ymaj_neg_inc == 0) fail("y-major negative slope decrement not exercised");
    if (ymaj_neg_noinc == 0) fail("y-major negative slope no-decrement not exercised");
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule
