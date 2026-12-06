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

  integer cnt, tmo, dec, nodec, up, dmpos, dmneg;
  integer pm, pn, dm, dn, mn_first;
  integer x_inc, x_noinc, y_inc, y_noinc;

  task fail(input [511:0] s);
    begin
      $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %0s", s);
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer adx, ady, expcnt, dmajor, dminor, is_x;
    begin
      adx = (bx > ax) ? bx - ax : ax - bx;
      ady = (by > ay) ? by - ay : ay - by;
      is_x = (adx > ady) ? 1 : 0;
      expcnt = ((adx > ady) ? adx : ady) + 1;
      dmajor = expcnt - 1;
      dminor = (adx > ady) ? ady : adx;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      rd = 1;
      cnt = 0; dec = 0; nodec = 0; up = 0; dmpos = 0; dmneg = 0; tmo = 0;
      pm = 0; pn = 0; mn_first = 0;
      while (tmo < 2000 && !(cnt > 0 && !busy)) begin
        @(posedge clk);
        #1;
        tmo = tmo + 1;
        if (valid) begin
          if (xmaj !== (is_x != 0)) fail("x_major_o wrong");
          if (cnt == 0) mn_first = mnr;
          else begin
            dm = maj - pm; dn = mnr - pn;
            if (dm == 1) dmpos = dmpos + 1;
            else if (dm == -1) dmneg = dmneg + 1;
            else fail("major step must be +-1");
            if (dn == -1) dec = dec + 1;
            else if (dn == 0) nodec = nodec + 1;
            else if (dn == 1) up = up + 1;
            else fail("minor step must be 0 or +-1");
          end
          pm = maj; pn = mnr;
          cnt = cnt + 1;
        end
      end
      rd = 0;
      if (tmo >= 2000) fail("timeout");
      if (cnt != expcnt) fail("pixel count mismatch");
      if (dmpos != 0 && dmneg != 0) fail("mixed major directions");
      if (up != 0 && dec != 0) fail("mixed minor directions");
      if (dec + up != dminor) fail("total minor change mismatch");
      if (dec + up + nodec != dmajor) fail("step count mismatch");
      if (is_x != 0 && dmneg != 0) fail("x-major major must increment");
      if (up == 0) begin
        // negative slope path: minor only decrements or holds
        if (is_x == 0 && dmpos != 0 && dec != 0)
          ; // y-major incrementing path is not the negative-slope path
        else begin
          if (is_x == 0 && dmneg == 0 && dmajor > 0) fail("y-major neg slope must decrement major");
          if (dec != dminor) fail("decrement-minor count mismatch");
          if (nodec != dmajor - dminor) fail("no-decrement count mismatch");
          if (pn - mn_first != -dminor) fail("final minor mismatch");
          if (is_x != 0) begin
            if (dec > 0) x_inc = x_inc + 1;
            if (nodec > 0) x_noinc = x_noinc + 1;
          end else begin
            if (dec > 0) y_inc = y_inc + 1;
            if (nodec > 0) y_noinc = y_noinc + 1;
          end
        end
      end
      repeat (3) @(negedge clk);
    end
  endtask

  integer i, j;
  integer sx [0:3];
  integer sy [0:3];
  integer dxs [0:5];
  integer dys [0:5];

  initial begin
    x_inc = 0; x_noinc = 0; y_inc = 0; y_noinc = 0;
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // x-major, various slopes and orderings
    run(0, 10, 20, 0);
    run(0, 5, 10, 0);
    run(0, 3, 10, 1);
    run(0, 4, 11, 0);
    run(20, 0, 0, 10);
    run(0, 10, 12, 9);
    run(10, 0, 0, 3);

    // y-major: all four orientations over several slopes
    dxs[0] = 5;  dys[0] = 10;
    dxs[1] = 3;  dys[1] = 12;
    dxs[2] = 2;  dys[2] = 7;
    dxs[3] = 1;  dys[3] = 9;
    dxs[4] = 4;  dys[4] = 5;
    dxs[5] = 6;  dys[5] = 8;
    for (i = 0; i < 6; i = i + 1) begin
      run(0, 0, dxs[i], dys[i]);
      run(dxs[i], dys[i], 0, 0);
      run(0, dys[i], dxs[i], 0);
      run(dxs[i], 0, 0, dys[i]);
    end

    if (x_inc == 0) fail("x-major minor decrement not exercised");
    if (x_noinc == 0) fail("x-major no-decrement not exercised");
    if (y_inc == 0) fail("y-major negative slope decrement not exercised");
    if (y_noinc == 0) fail("y-major negative slope no-decrement not exercised");
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule
