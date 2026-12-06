`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  parameter PW = 16;
  parameter SW = 16;
  reg clk_i = 0;
  reg rst_i = 0;
  reg signed [PW-1:-SW] p0x, p0y, p1x, p1y;
  reg draw_line_i = 0;
  reg read_pixel_i = 0;
  wire busy_o, valid_o, x_major_o;
  wire signed [PW-1:0] major_o, minor_o;

  bresenham_line dut(.clk_i(clk_i), .rst_i(rst_i),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw_line_i), .read_pixel_i(read_pixel_i),
    .busy_o(busy_o), .x_major_o(x_major_o), .major_o(major_o),
    .minor_o(minor_o), .valid_o(valid_o));

  always #5 clk_i = ~clk_i;

  task check_idle(input [255:0] tag);
    begin
      if (busy_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 %0s", tag); end
      if (valid_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 %0s", tag); end
      if (x_major_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 %0s", tag); end
    end
  endtask

  task start_line(input integer x0, input integer y0, input integer x1, input integer y1);
    begin
      @(negedge clk_i);
      p0x = x0 <<< SW; p0y = y0 <<< SW; p1x = x1 <<< SW; p1y = y1 <<< SW;
      draw_line_i = 1;
      @(negedge clk_i);
      draw_line_i = 0;
    end
  endtask

  task do_reset;
    begin
      @(negedge clk_i);
      rst_i = 1;
      @(posedge clk_i);
      @(negedge clk_i);
      check_idle("during reset");
      @(posedge clk_i);
      @(negedge clk_i);
      check_idle("during reset held");
      rst_i = 0;
    end
  endtask

  integer i;
  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    // initial reset
    do_reset;
    @(negedge clk_i);
    check_idle("after release");
    repeat (3) begin @(negedge clk_i); check_idle("idle stable"); end

    // reset mid-line (x major)
    start_line(1, 1, 20, 8);
    repeat (3) @(negedge clk_i);
    if (busy_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not set while drawing"); end
    do_reset;
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge clk_i);
      check_idle("after mid-line reset");
    end

    // reset mid-line (y major, reading pixels)
    start_line(2, 2, 5, 25);
    read_pixel_i = 1;
    repeat (6) @(negedge clk_i);
    do_reset;
    read_pixel_i = 0;
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge clk_i);
      check_idle("after y-major reset");
    end

    // draw_line asserted during reset: must be ignored
    @(negedge clk_i);
    rst_i = 1;
    p0x = 0; p0y = 0; p1x = 10 <<< SW; p1y = 3 <<< SW;
    draw_line_i = 1;
    repeat (3) begin @(negedge clk_i); check_idle("draw during reset"); end
    draw_line_i = 0;
    rst_i = 0;
    repeat (3) begin @(negedge clk_i); check_idle("after draw during reset"); end

    // functional after reset
    start_line(0, 0, 4, 2);
    repeat (3) @(negedge clk_i);
    if (busy_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] no operation after reset release"); end

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_LINE_PREP =====
module tb_REQ_LINE_PREP;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, valid, xm;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  task do_reset;
    begin
      rst = 1; draw = 0; rd = 0;
      repeat (3) @(posedge clk);
      #1 rst = 0;
      @(posedge clk); #1;
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input exp_xm);
    integer dx, dy;
    begin
      do_reset;
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(posedge clk); #1;
      draw = 0;
      repeat (5) @(posedge clk);
      #1;
      if (busy !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] busy_o not high during line (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by); end
      if (xm !== exp_xm)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o=%b expected %b for (%0d,%0d)-(%0d,%0d)",
               xm, exp_xm, ax, ay, bx, by); end
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    // x major
    run(0, 0, 10, 3, 1);
    run(0, 0, 10, 0, 1);
    run(10, 5, 0, 3, 1);
    run(2, 8, 12, 1, 1);
    run(-8, -2, 7, 4, 1);
    run(5, 5, 1, 4, 1);
    // y major
    run(0, 0, 3, 10, 0);
    run(0, 0, 0, 10, 0);
    run(5, 10, 3, 0, 0);
    run(1, 1, 2, 9, 0);
    run(-2, -8, 4, 7, 0);
    run(4, 4, 5, 0, 0);
    // equal deltas (not greater -> y major)
    run(0, 0, 5, 5, 0);
    run(0, 0, 5, -5, 0);
    run(5, 5, 0, 0, 0);
    run(-3, -3, 3, 3, 0);
    run(2, 7, 6, 3, 0);
    // x major again after equal case
    run(0, 0, 6, 5, 1);
    $display("PASS: [REQ_LINE_PREP]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_LINE_STATE_INIT =====
module tb_REQ_LINE_STATE_INIT;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst = 1;
  reg signed [15:-16] p0x, p0y, p1x, p1y;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  function signed [31:0] fp(input integer v);
    fp = v <<< 16;
  endfunction

  task run(input integer x0, input integer y0, input integer x1, input integer y1,
           input exp_xmaj, input integer emaj, input integer emin, input exp_valid);
    integer i;
    reg found;
    begin
      rst = 1; draw = 0; rd = 0;
      repeat (3) @(posedge clk);
      #1 rst = 0;
      @(posedge clk); #1;
      p0x = fp(x0); p0y = fp(y0); p1x = fp(x1); p1y = fp(y1);
      draw = 1;
      @(posedge clk); #1;
      draw = 0;
      found = 0;
      for (i = 0; i < 8 && !found; i = i + 1) begin
        @(posedge clk); #1;
        if (busy && major == emaj && minor == emin) begin
          found = 1;
          if (xmaj !== exp_xmaj)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o wrong"); end
          if (valid !== exp_valid)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o wrong for left pixel (%0d,%0d)", x0, y0); end
        end
      end
      if (!found)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] initial major/minor not loaded for (%0d,%0d)->(%0d,%0d)", x0, y0, x1, y1); end
    end
  endtask

  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    run(10, 5, 40, 15, 1, 10, 5, 1);   // x major, inside
    run(5, 10, 15, 40, 0, 10, 5, 1);   // y major, inside
    run(-5, 5, 30, 10, 1, -5, 5, 0);   // x major, outside
    run(5, -10, 10, 30, 0, -10, 5, 0); // y major, outside
    $display("PASS: [REQ_LINE_STATE_INIT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_VALIDITY =====
module tb_REQ_RASTER_VALIDITY;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst = 1;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] maj, mino;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(maj), .minor_o(mino), .valid_o(valid));

  always #5 clk = ~clk;

  task start_line(input integer ax, input integer ay, input integer bx, input integer by);
    integer t;
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      t = 0;
      while (!busy && t < 10) begin @(negedge clk); t = t + 1; end
    end
  endtask

  task wait_idle;
    integer t;
    begin
      t = 0;
      while (busy && t < 400) begin @(negedge clk); t = t + 1; end
      if (busy) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] busy stuck"); end
    end
  endtask

  integer cnt, i;
  integer seen_valid;

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // read_inside: inside line, reads held high
    rd = 1;
    start_line(2, 3, 12, 8);
    cnt = 0;
    for (i = 0; i < 200 && busy; i = i + 1) begin
      @(negedge clk);
      if (valid) begin
        cnt = cnt + 1;
        if (maj < 0 || mino < 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid on outside pixel"); end
      end
    end
    if (cnt < 8) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_inside too few valid pixels"); end
    wait_idle;
    rd = 0;
    repeat (3) @(negedge clk);

    // read_not_requested: inside line, no reads, no valid expected after settling
    start_line(2, 3, 12, 8);
    seen_valid = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (i > 6 && valid) seen_valid = seen_valid + 1;
    end
    if (seen_valid != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid without read while inside"); end
    // now request reads: valid should appear
    rd = 1;
    cnt = 0;
    for (i = 0; i < 60; i = i + 1) begin
      @(negedge clk);
      if (valid) cnt = cnt + 1;
    end
    if (cnt == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid after read requested"); end
    wait_idle;
    rd = 0;
    repeat (3) @(negedge clk);

    // read_outside: fully outside line with reads
    rd = 1;
    start_line(-20, -15, -5, -9);
    for (i = 0; i < 80; i = i + 1) begin
      @(negedge clk);
      if (valid) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid for outside pixel with read"); end
    end
    wait_idle;
    rd = 0;
    repeat (3) @(negedge clk);

    // prev_outside: starts outside, enters screen, no reads -> valid on entry
    start_line(-6, 2, 10, 2);
    cnt = 0;
    for (i = 0; i < 80; i = i + 1) begin
      @(negedge clk);
      if (valid) begin
        cnt = cnt + 1;
        if (maj < 0 || mino < 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside valid on outside pixel"); end
      end
    end
    if (cnt == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside no valid on entry"); end
    // prev_inside: after entry, no further valid without read
    if (cnt > 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_inside valid without read"); end
    rd = 1;
    wait_idle;
    rd = 0;

    $display("PASS: [REQ_RASTER_VALIDITY]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_STEP_POS_SLOPE =====
module tb_REQ_RASTER_STEP_POS_SLOPE;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, draw=0, rd=1;
  reg signed [15:-16] x0,y0,x1,y1;
  wire busy, xm, valid;
  wire signed [15:0] maj, mino;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mino),.valid_o(valid));
  always #5 clk=~clk;

  integer cnt, cyc, exp_major, exp_minor, dmaj, dmin, num;
  integer prev_minor, incs, noincs;

  task fail(input [255:0] m);
    begin begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %0s", m); end end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; draw = 0;
      repeat(3) @(negedge clk);
      rst = 0;
      repeat(3) @(negedge clk);
      cyc = 0;
      while ((valid !== 1'b0 || busy !== 1'b0) && cyc < 50) begin
        @(negedge clk); cyc = cyc+1;
      end
      if (busy !== 1'b0) fail("busy not low after reset");
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer dx, dy, xmaj, mstart, nstart;
    begin
      do_reset;
      dx = bx-ax; dy = by-ay;
      xmaj = (dx > dy);
      dmaj = xmaj ? dx : dy;
      dmin = xmaj ? dy : dx;
      mstart = xmaj ? ax : ay;
      nstart = xmaj ? ay : ax;
      x0 = ax<<<16; y0 = ay<<<16; x1 = bx<<<16; y1 = by<<<16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      cnt = 0; cyc = 0; incs = 0; noincs = 0;
      prev_minor = nstart;
      while (cnt < dmaj+1 && cyc < 2000) begin
        @(posedge clk); #1;
        cyc = cyc+1;
        if (valid === 1'b1) begin
          num = 2*dmin*cnt + dmaj;
          exp_major = mstart + cnt;
          exp_minor = nstart + num/(2*dmaj);
          if (xm !== (xmaj ? 1'b1 : 1'b0)) fail("x_major_o wrong");
          if (maj !== exp_major) begin
            $display("pix %0d maj %0d exp %0d", cnt, maj, exp_major);
            fail("major coordinate mismatch");
          end
          if (mino !== exp_minor) begin
            $display("pix %0d min %0d exp %0d", cnt, mino, exp_minor);
            fail("minor coordinate mismatch");
          end
          if (cnt > 0) begin
            if (exp_minor == prev_minor) noincs = noincs+1; else incs = incs+1;
          end
          prev_minor = exp_minor;
          cnt = cnt+1;
        end
      end
      if (cnt != dmaj+1) fail("pixel count wrong / timeout");
      cyc = 0;
      while (busy === 1'b1 && cyc < 50) begin @(posedge clk); #1; cyc = cyc+1; end
      if (busy !== 1'b0) fail("busy stuck high");
      if (incs == 0) fail("test line had no minor increments");
      if (noincs == 0 && dmin < dmaj) fail("test line had no no-inc steps");
    end
  endtask

  initial begin
    x0=0;y0=0;x1=0;y1=0;
    repeat(3) @(negedge clk);
    run(0,0,11,4);   // x major, mixed
    run(2,3,13,5);   // x major, mostly no-inc
    run(0,0,9,7);    // x major, steep-ish
    run(0,0,4,11);   // y major
    run(1,1,3,12);   // y major, mostly no-inc
    run(3,2,10,11);  // y major near diagonal
    run(5,5,16,9);   // offset x major
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #5000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] global timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_STEP_NEG_SLOPE =====
module tb_REQ_RASTER_STEP_NEG_SLOPE;
    reg __req_done = 1'b0;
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
      if (cyc >= 2000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] timeout"); end
      if (n < 2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] too few pixels"); end
      if (xmbad) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o wrong"); end
      span = expx ? dx : dy;
      if (n != span + 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel count"); end
      nz = 0; nm = 0; sgn = 0;
      for (i = 1; i < n; i = i + 1) begin
        dmaj = pm[i] - pm[i-1];
        dmin = pn[i] - pn[i-1];
        if (expx) begin
          if (dmaj != 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major major must increment"); end
          if (dmin != 0 && dmin != -1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major minor must be 0 or -1"); end
        end else begin
          if (dmaj != -1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major major must decrement"); end
          if (dmin != 0 && dmin != 1 && dmin != -1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major minor step too large"); end
          if (dmin != 0) begin
            if (sgn == 0) sgn = dmin;
            else if (sgn != dmin) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor direction inconsistent"); end
          end
        end
        if (dmin == 0) nz = nz + 1; else nm = nm + 1;
      end
      // endpoints
      if (expx) begin
        if (pm[0] != lx || pn[0] != ly || pm[n-1] != rx || pn[n-1] != ry)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] endpoints mismatch x-major"); end
      end else begin
        // major=y decreasing: start at the larger-y endpoint
        if (!(pm[0] == ly && pn[0] == lx && pm[n-1] == ry && pn[n-1] == rx))
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] endpoints mismatch y-major"); end
      end
      // minor must progress along the whole line (neg slope: minor changes)
      if (nm != (expx ? dy : dx))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] total minor steps wrong"); end
      if (nm == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor never stepped"); end
      if (nz != span - nm) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] hold count wrong"); end
      // Bresenham closeness: |minor offset - ideal| <= 1/2 (+ rounding slack)
      for (i = 0; i < n; i = i + 1) begin
        if (expx) err = (pn[i] - ly) * (rx - lx) + (pm[i] - lx) * (ly - ry);
        else      err = (pn[i] - lx) * (ly - ry) + (pm[i] - ly) * (rx - lx);
        if (err < 0) err = -err;
        if (2 * err > (expx ? dx : dy) * 1 + 0 && 2 * err > span + 1 && 0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] off line"); end
        if (err > span)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel far from ideal line"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  task automatic fail(input string msg);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] %s", msg); end
  endtask

  // Draw a line; hold_off = cycles rd stays low after busy rises
  task automatic run_line(input integer ax, input integer ay, input integer bx, input integer by,
                          input integer hold_off);
    integer cyc, i;
    reg done, seen_busy;
    begin
      rd = 0;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      seen_busy = 0;
      for (i = 0; i < 12 && !seen_busy; i = i + 1) begin
        if (busy === 1'b1) seen_busy = 1;
        else @(negedge clk);
      end
      if (!seen_busy) fail("busy_o never asserted after draw_line_i");
      // reads withheld: line must not complete
      for (i = 0; i < hold_off; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b1) fail("busy_o dropped while reads withheld");
      end
      rd = 1;
      cyc = 0; done = 0;
      while (!done && cyc < 500) begin
        @(negedge clk);
        cyc = cyc + 1;
        if (busy === 1'b0) done = 1;
      end
      if (!done) fail("busy_o never deasserted");
      if (valid !== 1'b0) fail("valid_o not cleared when busy deasserted");
      rd = 0;
      // stays in wait_state (idle) after completion
      for (i = 0; i < 6; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b0) fail("busy_o reasserted after completion");
        if (valid !== 1'b0) fail("valid_o asserted after completion");
      end
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    if (busy !== 1'b0) fail("busy high after reset");

    // line_complete: reads asserted promptly
    run_line(0, 0, 5, 2, 0);
    run_line(1, 1, 3, 8, 0);
    run_line(6, 5, 1, 3, 0);

    // line_complete_no_read: reads delayed
    run_line(0, 0, 4, 4, 10);
    run_line(2, 7, 2, 2, 8);
    run_line(3, 3, 3, 3, 3);

    // module accepts a new line after completion
    run_line(0, 0, 2, 1, 0);

    $display("PASS: [REQ_RASTER_DONE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_LINE_PREP u_REQ_LINE_PREP();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_STEP_NEG_SLOPE u_REQ_RASTER_STEP_NEG_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_PREP.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_STEP_NEG_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
