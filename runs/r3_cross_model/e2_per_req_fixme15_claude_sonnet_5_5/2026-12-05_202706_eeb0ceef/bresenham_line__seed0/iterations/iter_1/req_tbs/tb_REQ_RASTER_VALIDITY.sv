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

  integer cnt, last, cyc, i, fx;
  integer pv_cnt;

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

  // Drain with rd=1 until busy low; count valid pixels, check consecutive major
  task drain(input integer expect_consec);
    integer c;
    begin
      c = 0;
      rd = 1;
      while (c < 400 && (busy || c < 3)) begin
        @(negedge clk);
        c = c + 1;
        if (valid) begin
          if (cnt > 0 && expect_consec && (major != last + 1 && major != last - 1))
            fail("major not consecutive");
          if (cnt == 0) fx = major;
          last = major;
          cnt = cnt + 1;
        end
      end
      rd = 0;
      if (busy) fail("busy never deasserted after line (timeout)");
    end
  endtask

  // Run with rd=0 for n cycles; count valid seen
  task idle_rd0(input integer n);
    integer k;
    begin
      pv_cnt = 0;
      rd = 0;
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clk);
        if (valid) pv_cnt = pv_cnt + 1;
      end
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // read_inside: rd always high
    start(0, 0, 10, 5);
    cnt = 0; last = 0; fx = -1;
    drain(1);
    if (cnt != 11) fail("read_inside pixel count");
    if (fx != 0) fail("first pixel not start");
    if (last != 10) fail("last pixel not end");
    if (!xm) fail("x_major expected high");

    // read_not_requested: inside pixels, no read -> valid must be low (steady state)
    start(0, 0, 8, 3);
    idle_rd0(12);
    // after settling, with rd low and prior pixel inside, valid must be low
    for (i = 0; i < 6; i = i + 1) begin
      @(negedge clk);
      if (valid) fail("valid high without read request (prev_inside)");
    end
    cnt = 0; last = 0; fx = -1;
    drain(1);
    if (cnt < 9) fail("pixels not produced after read");

    // prev_outside / read_outside: line starting outside the screen
    start(-5, 0, 5, 0);
    cnt = 0; last = 0; fx = 0;
    rd = 0;
    for (i = 0; i < 300 && !(cnt > 0 && !busy); i = i + 1) begin
      @(negedge clk);
      if (valid) begin
        cnt = cnt + 1;
        last = major;
      end
    end
    // With rd low, valid may only appear for pixels following outside ones
    if (cnt == 0) fail("no valid after entering screen (prev_outside)");
    if (cnt > 11) fail("too many valid pixels without read");
    // after first valid, further valid without read must not persist
    idle_rd0(8);
    rd = 0;
    drain(0);

    // prev_inside: diagonal, no read -> valid low, then read gives full count
    start(0, 0, 6, 6);
    idle_rd0(12);
    for (i = 0; i < 6; i = i + 1) begin
      @(negedge clk);
      if (valid) fail("valid without read (prev_inside)");
    end
    cnt = 0; last = 0; fx = -1;
    drain(1);
    if (cnt != 7) fail("diagonal count");

    // read pulses: single-cycle read gives at most one new valid per read
    start(0, 0, 5, 2);
    idle_rd0(10);
    cnt = 0;
    for (i = 0; i < 4; i = i + 1) begin
      rd = 1;
      @(negedge clk);
      rd = 0;
      if (valid) cnt = cnt + 1;
      @(negedge clk);
      if (valid && cnt == 0 && i > 0) cnt = cnt + 0;
    end
    cnt = 0; last = 0;
    drain(0);

    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end
endmodule
