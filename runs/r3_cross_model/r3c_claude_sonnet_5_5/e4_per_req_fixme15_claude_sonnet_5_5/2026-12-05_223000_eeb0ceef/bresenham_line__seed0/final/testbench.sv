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

  task chk_idle(input [255:0] tag);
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

  task do_reset_check(input [255:0] tag);
    begin
      @(negedge clk_i);
      rst_i = 1;
      @(negedge clk_i);
      chk_idle(tag);
      @(negedge clk_i);
      chk_idle(tag);
      rst_i = 0;
      @(negedge clk_i);
      chk_idle(tag);
      repeat (3) @(negedge clk_i);
      chk_idle(tag);
    end
  endtask

  integer i;
  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    // initial reset
    rst_i = 1;
    repeat (3) @(negedge clk_i);
    chk_idle("initial");
    rst_i = 0;
    repeat (3) @(negedge clk_i);
    chk_idle("after release, no draw");

    // reset during active drawing (x-major) at several points
    for (i = 0; i < 4; i = i + 1) begin
      start_line(2, 1, 20, 9);
      read_pixel_i = 1;
      repeat (i * 2 + 1) @(negedge clk_i);
      if (i == 0 && busy_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy not set during draw"); end
      do_reset_check("mid-draw x-major");
      read_pixel_i = 0;
    end

    // y-major line, reset
    start_line(1, 2, 5, 25);
    read_pixel_i = 1;
    repeat (6) @(negedge clk_i);
    do_reset_check("mid-draw y-major");
    read_pixel_i = 0;

    // reset with draw_line_i asserted simultaneously
    @(negedge clk_i);
    p0x = 0; p0y = 0; p1x = 10 <<< SW; p1y = 3 <<< SW;
    draw_line_i = 1;
    rst_i = 1;
    @(negedge clk_i);
    chk_idle("reset with draw");
    draw_line_i = 0;
    rst_i = 0;
    repeat (3) @(negedge clk_i);
    chk_idle("after reset+draw");

    // normal operation after reset
    start_line(0, 0, 6, 2);
    read_pixel_i = 1;
    repeat (2) @(negedge clk_i);
    if (busy_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy not asserted after reset release draw"); end
    if (x_major_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major not set for x-major line after reset"); end
    repeat (60) @(negedge clk_i);
    read_pixel_i = 0;
    if (busy_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy stuck after line completes"); end

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_LINE_STATE_INIT =====
module tb_REQ_LINE_STATE_INIT;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor),
    .valid_o(valid));

  always #5 clk = ~clk;

  task run(input integer ax0, input integer ay0, input integer ax1, input integer ay1,
           input exp_xmaj, input integer exp_major, input integer exp_minor,
           input exp_valid);
    integer i;
    reg found;
    reg signed [15:0] em, en;
    begin
      em = exp_major;
      en = exp_minor;
      found = 0;
      @(negedge clk);
      x0 = ax0 <<< 16; y0 = ay0 <<< 16;
      x1 = ax1 <<< 16; y1 = ay1 <<< 16;
      rd = 0;
      draw = 1;
      @(negedge clk);
      draw = 0;
      for (i = 0; i < 10 && !found; i = i + 1) begin
        @(negedge clk);
        if (busy === 1'b1 && xmaj === exp_xmaj && major === em && minor === en)
          found = 1;
      end
      if (!found)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] init values never seen: busy=%b xmaj=%b major=%0d minor=%0d exp xmaj=%b major=%0d minor=%0d",
               busy, xmaj, major, minor, exp_xmaj, exp_major, exp_minor); end
      if (busy !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o not high"); end
      if (xmaj !== exp_xmaj) begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o wrong"); end
      if (major !== em) begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] major_o wrong"); end
      if (minor !== en) begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] minor_o wrong"); end
      if (valid !== exp_valid)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o wrong got %0b exp %0b", valid, exp_valid); end
      // still busy next cycle (in raster_state)
      @(negedge clk);
      if (busy !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] busy_o dropped after line_state"); end
      if (xmaj !== exp_xmaj) begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o changed after line_state"); end
      // reset to idle
      rst = 1;
      @(negedge clk);
      @(negedge clk);
      rst = 0;
      @(negedge clk);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // x major, left inside
    run(10, 20, 50, 30, 1, 10, 20, 1);
    // x major, reordered endpoints
    run(50, 30, 10, 20, 1, 10, 20, 1);
    // y major, bottom inside
    run(20, 10, 30, 50, 0, 10, 20, 1);
    // y major, reordered endpoints
    run(30, 50, 20, 10, 0, 10, 20, 1);
    // x major, left outside
    run(-10, 5, 30, 10, 1, -10, 5, 0);
    // y major, left outside
    run(5, -10, 10, 30, 0, -10, 5, 0);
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
  wire busy, xm, valid;
  wire signed [15:0] maj, mnr;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(mnr), .valid_o(valid));

  always #5 clk = ~clk;

  integer nvalid;

  // advance one cycle, then check outputs (at negedge, settled)
  task step;
    begin
      @(negedge clk);
      if (valid === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o is X"); end
      if (valid === 1'b1) begin
        if (maj < 0 || mnr < 0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid asserted for outside pixel"); end
        nvalid = nvalid + 1;
      end
    end
  endtask

  task start_line(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      nvalid = 0;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
    end
  endtask

  // hold rd=1 until not busy
  task finish_line;
    integer t;
    begin
      rd = 1;
      t = 0;
      step;
      while (busy && t < 1000) begin
        step;
        t = t + 1;
      end
      if (busy) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] timeout, still busy with read held"); end
      rd = 0;
      repeat (3) step;
    end
  endtask

  // inside line: read for a few pixels, then withhold read, check valid stays low
  task test_inside_stall(input integer ax, input integer ay, input integer bx, input integer by);
    integer t, i;
    begin
      start_line(ax, ay, bx, by);
      rd = 1;
      t = 0;
      while (nvalid < 3 && t < 200) begin
        step;
        t = t + 1;
      end
      if (nvalid < 3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid pixels with read (read_inside)"); end
      rd = 0;
      step; step; // flush registered valid
      for (i = 0; i < 6; i = i + 1) begin
        step;
        if (valid !== 1'b0)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid without read while prev inside"); end
        if (busy !== 1'b1)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] line ended without reads (read_not_requested)"); end
      end
      // resume reading
      nvalid = 0;
      rd = 1;
      step; step;
      if (nvalid == 0 && busy)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid after read resumed"); end
      finish_line;
    end
  endtask

  // starts outside, read not requested: outside pixels must progress (prev_outside)
  // and never be valid; once inside, valid may come without read
  task test_outside_start(input integer ax, input integer ay, input integer bx, input integer by);
    integer t;
    begin
      start_line(ax, ay, bx, by);
      rd = 0;
      t = 0;
      step;
      while (busy && nvalid == 0 && t < 300) begin
        step;
        t = t + 1;
      end
      if (busy && nvalid == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] stalled on outside pixels without read (prev_outside)"); end
      finish_line;
      if (nvalid == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid pixels for line entering screen"); end
    end
  endtask

  // fully outside: never valid, with or without read
  task test_all_outside(input integer rdv);
    integer t;
    begin
      start_line(-9, -9, -2, -4);
      rd = rdv;
      t = 0;
      step;
      while (busy && t < 1000) begin
        step;
        t = t + 1;
      end
      if (busy) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] outside line did not finish"); end
      if (nvalid != 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid for fully outside line (read_outside)"); end
      rd = 0;
      repeat (3) step;
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    nvalid = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) step;

    // read_inside, read_not_requested (x-major and y-major)
    test_inside_stall(2, 2, 14, 6);
    test_inside_stall(3, 1, 6, 12);
    // prev_outside / read_outside
    test_outside_start(-5, 3, 8, 3);
    test_outside_start(3, -6, 3, 7);
    test_all_outside(1);
    test_all_outside(0);
    // prev_inside again after outside
    test_inside_stall(4, 4, 16, 9);

    $display("PASS: [REQ_RASTER_VALIDITY]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_STEP_POS_SLOPE =====
module tb_REQ_RASTER_STEP_POS_SLOPE;
    reg __req_done = 1'b0;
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
    #3000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] timeout"); end
  end

  integer total_inc, total_noinc;

  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer dx, dy, dmaj, dmin, em, en, cnt, cyc;
    integer pm, pn, dev, incs, noincs, obs_x;
    reg started, tie, axis_known;
    begin
      dx = bx - ax; dy = by - ay;
      tie = (dx == dy);
      dmaj = 0; dmin = 0; em = 0; en = 0; obs_x = 0;
      axis_known = 0;
      if (!tie) begin
        obs_x = (dx > dy);
        axis_known = 1;
      end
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
          if (cnt == 0 && tie) begin
            obs_x = (xmaj === 1'b1);
            if (xmaj !== 1'b0 && xmaj !== 1'b1)
              begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o is X on tie line (%0d,%0d)-(%0d,%0d)", ax, ay, bx, by); end
          end
          if (xmaj !== obs_x[0])
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o wrong: got %b exp %0d line (%0d,%0d)-(%0d,%0d)",
                   xmaj, obs_x, ax, ay, bx, by); end
          dmaj = obs_x ? dx : dy;
          dmin = obs_x ? dy : dx;
          em = obs_x ? ax : ay;
          en = obs_x ? ay : ax;
          if (cnt > dmaj)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] too many pixels"); end
          if (^{major, minor} === 1'bx)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] X on outputs"); end
          if (cnt == 0) begin
            if (major != em || minor != en)
              begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] start pixel got (%0d,%0d) exp (%0d,%0d)",
                     major, minor, em, en); end
          end else begin
            if (major != pm + 1)
              begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major not incremented by 1: %0d after %0d (line %0d,%0d-%0d,%0d)",
                     major, pm, ax, ay, bx, by); end
            if (minor == pn) noincs = noincs + 1;
            else if (minor == pn + 1) incs = incs + 1;
            else
              begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor step invalid: %0d after %0d (line %0d,%0d-%0d,%0d)",
                     minor, pn, ax, ay, bx, by); end
          end
          dev = (minor - en) * dmaj - dmin * cnt;
          if (dev < 0) dev = -dev;
          if (2*dev > dmaj)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel %0d (%0d,%0d) deviates from line (%0d,%0d)-(%0d,%0d)",
                   cnt, major, minor, ax, ay, bx, by); end
          pm = major; pn = minor;
          cnt = cnt + 1;
        end
        cyc = cyc + 1;
      end
      if (cyc >= 2000)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] never finished"); end
      if (cnt != dmaj + 1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel count %0d exp %0d line (%0d,%0d)-(%0d,%0d)", cnt, dmaj+1, ax, ay, bx, by); end
      if (pm != (em + dmaj))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] final major %0d exp %0d", pm, em + dmaj); end
      if (pn != (en + dmin))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] final minor %0d exp %0d", pn, en + dmin); end
      if (incs != dmin)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] minor inc count %0d exp %0d", incs, dmin); end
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
    run(0, 0, 10, 4);   // x-major, mixed
    run(0, 0, 4, 10);   // y-major
    run(2, 3, 12, 13);  // tie diagonal
    run(1, 1, 9, 2);    // x-major, mostly no inc
    run(5, 5, 8, 15);   // y-major
    run(0, 0, 7, 0);    // flat
    run(3, 2, 20, 12);  // x-major mixed
    run(2, 4, 9, 22);   // y-major mixed
    if (total_inc == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] no minor increment observed"); end
    if (total_noinc == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] no non-increment observed"); end
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] maj, min;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(maj), .minor_o(min), .valid_o(valid));

  always #5 clk = ~clk;

  integer cnt, t;

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] %0s", msg); end
    end
  endtask

  task start_line(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      t = 0;
      while (busy !== 1'b1 && t < 50) begin @(negedge clk); t = t + 1; end
      if (busy !== 1'b1) fail("busy never asserted");
    end
  endtask

  // Wait for busy to fall; valid must be 0 at that same sample.
  task wait_done;
    begin
      t = 0;
      while (busy === 1'b1 && t < 1000) begin
        @(negedge clk);
        if (busy === 1'b1 && valid === 1'b1) cnt = cnt + 1;
        t = t + 1;
      end
      if (busy !== 1'b0) fail("line never completed");
      if (valid !== 1'b0) fail("valid_o not cleared when busy_o deasserted");
      rd = 0;
    end
  endtask

  // After completion: busy stays low without draw_line_i
  task idle_check;
    integer k;
    begin
      for (k = 0; k < 4; k = k + 1) begin
        @(negedge clk);
        if (busy !== 1'b0) fail("busy_o not low after completion");
      end
    end
  endtask

  task run_with_read(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      start_line(ax, ay, bx, by);
      rd = 1;
      cnt = 0;
      wait_done;
      if (cnt < 1) fail("no valid pixels produced");
      idle_check;
    end
  endtask

  task run_no_read(input integer ax, input integer ay, input integer bx, input integer by);
    integer k;
    begin
      start_line(ax, ay, bx, by);
      rd = 0;
      for (k = 0; k < 20; k = k + 1) begin
        @(negedge clk);
        if (busy !== 1'b1) fail("busy_o dropped without reads");
      end
      rd = 1;
      cnt = 0;
      wait_done;
      idle_check;
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    if (busy !== 1'b0) fail("busy high after reset");

    // line_complete
    run_with_read(0, 0, 5, 2);
    run_with_read(0, 0, 2, 6);
    run_with_read(10, 10, 3, 4);
    run_with_read(1, 1, 8, 1);
    run_with_read(2, 3, 7, 9);

    // line_complete_no_read
    run_no_read(0, 0, 6, 3);
    run_no_read(4, 1, 4, 7);

    $display("PASS: [REQ_RASTER_DONE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_LINE_STATE_INIT u_REQ_LINE_STATE_INIT();
    tb_REQ_RASTER_VALIDITY u_REQ_RASTER_VALIDITY();
    tb_REQ_RASTER_STEP_POS_SLOPE u_REQ_RASTER_STEP_POS_SLOPE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_LINE_STATE_INIT.__req_done && u_REQ_RASTER_VALIDITY.__req_done && u_REQ_RASTER_STEP_POS_SLOPE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
