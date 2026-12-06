module tb_REQ_RASTER_VALIDITY;
  reg clk = 0;
  reg rst = 1;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xm, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  integer cnt, last, fx, i, c, lo, hi;

  task fail(input string msg);
    $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %0s", msg);
  endtask

  task start(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
    end
  endtask

  // Run n cycles with given rd; count valid pixels, record first/last major,
  // check valid is never X and pixels stay in [lo,hi] and monotonic increasing.
  task run(input integer n, input reg r);
    integer k;
    begin
      rd = r;
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clk);
        if (valid === 1'bx) fail("valid_o is X");
        if (valid === 1'b1) begin
          if (major < lo || major > hi) fail("pixel major outside line range");
          if (cnt > 0 && major < last) fail("major not monotonic");
          if (cnt == 0) fx = major;
          last = major;
          cnt = cnt + 1;
        end
      end
    end
  endtask

  task wait_idle;
    integer k;
    begin
      rd = 1;
      k = 0;
      while (busy !== 1'b0 && k < 400) begin
        @(negedge clk);
        k = k + 1;
      end
      if (busy !== 1'b0) fail("busy never deasserted (timeout)");
      rd = 0;
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // read_inside: rd high from start -> every pixel valid, exact count
    lo = 0; hi = 10; cnt = 0; last = 0; fx = -1;
    rd = 1;
    start(0, 0, 10, 5);
    run(60, 1);
    if (cnt != 11) fail("read_inside: expected 11 valid pixels");
    if (fx != 0) fail("first pixel not start");
    if (last != 10) fail("last pixel not end");
    if (xm !== 1'b1 && busy === 1'b1) fail("x_major expected high");
    wait_idle;

    // read_not_requested: rd low throughout, inside pixels -> at most the first valid
    lo = 0; hi = 8; cnt = 0; last = 0; fx = -1;
    rd = 0;
    start(0, 0, 8, 3);
    run(40, 0);
    if (cnt > 1) fail("valid asserted repeatedly without read (prev_inside)");
    // once settled, valid must stay low with no read
    for (i = 0; i < 6; i = i + 1) begin
      @(negedge clk);
      if (valid !== 1'b0 && busy === 1'b0) fail("valid high while idle");
    end
    // now request reads: any pixels delivered must be in range and monotonic
    c = cnt;
    run(40, 1);
    if (cnt > 9) fail("too many valid pixels for 9-pixel line");
    wait_idle;

    // prev_outside / read_outside: line starting off-screen, rd low
    lo = -5; hi = 5; cnt = 0; last = 0; fx = -1;
    rd = 0;
    start(-5, 0, 5, 0);
    run(60, 0);
    if (cnt > 11) fail("too many valid pixels without read (outside)");
    wait_idle;

    // outside line with rd high: valid pixels bounded by line length, ends at end
    lo = -5; hi = 5; cnt = 0; last = 0; fx = -1;
    rd = 1;
    start(-5, 0, 5, 0);
    run(60, 1);
    if (cnt > 11) fail("read_outside: too many valid pixels");
    if (cnt == 0) fail("read_outside: no valid pixels with rd high");
    if (last != 5) fail("read_outside: last valid pixel not line end");
    wait_idle;

    // prev_inside: diagonal, no read -> at most one valid; with rd high from start -> 7
    lo = 0; hi = 6; cnt = 0; last = 0; fx = -1;
    rd = 0;
    start(0, 0, 6, 6);
    run(30, 0);
    if (cnt > 1) fail("prev_inside: valid without read");
    wait_idle;

    lo = 0; hi = 6; cnt = 0; last = 0; fx = -1;
    rd = 1;
    start(0, 0, 6, 6);
    run(40, 1);
    if (cnt != 7) fail("diagonal count with read");
    if (fx != 0 || last != 6) fail("diagonal endpoints");
    wait_idle;

    // mixed read: toggle rd during a line; pixels stay in range, monotonic
    lo = 0; hi = 5; cnt = 0; last = 0; fx = -1;
    rd = 0;
    start(0, 0, 5, 2);
    for (i = 0; i < 12; i = i + 1) begin
      run(1, 1);
      run(2, 0);
    end
    if (cnt > 6) fail("mixed read: too many valid pixels");
    wait_idle;

    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end
endmodule
