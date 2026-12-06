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

  integer cnt, last, cyc, i;
  integer exp_minor;
  integer fx, fy;

  task fail(input [255:0] msg);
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

  // Run the line with a read pattern; mode 0: read always, 1: never until later, 2: read always (outside test)
  task run(input integer mode, input integer dx, input integer ndiff);
    begin
      cnt = 0; last = -100000; cyc = 0;
      while (cyc < 600 && cnt < dx + 1) begin
        @(negedge clk);
        cyc = cyc + 1;
        if (mode == 0) rd = 1;
        else rd = (cyc > 12);
        if (valid) begin
          if (cnt > 0 && major != last + 1) fail("major not consecutive");
          if (cnt == 0) fx = major;
          last = major;
          cnt = cnt + 1;
          if (major < 0 || minor < 0) fail("outside pixel reported valid");
        end
      end
      rd = 0;
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // read_inside: read always high, inside line
    start(0, 0, 10, 5);
    run(0, 10, 0);
    if (cnt != 11) fail("read_inside pixel count");
    if (fx != 0) fail("first pixel not start");
    if (last != 10) fail("last pixel not end");
    if (minor < 0 || minor > 5) fail("final minor out of range");
    repeat (5) @(negedge clk);
    if (busy) fail("still busy after line");

    // read_not_requested: no read for first cycles, valid must stay low
    start(0, 0, 8, 3);
    rd = 0;
    for (i = 0; i < 10; i = i + 1) begin
      @(negedge clk);
      if (valid && i > 6) fail("valid high without read request (inside)");
    end
    cnt = 0;
    for (i = 0; i < 200 && cnt < 9; i = i + 1) begin
      rd = 1;
      @(negedge clk);
      if (valid) cnt = cnt + 1;
    end
    rd = 0;
    if (cnt < 9) fail("pixels not produced after read");
    repeat (5) @(negedge clk);

    // prev_outside / read_outside: line starting outside the screen
    start(-5, 0, 5, 0);
    cnt = 0; last = -100;
    for (i = 0; i < 300 && last < 5; i = i + 1) begin
      rd = 0;
      @(negedge clk);
      if (valid) begin
        if (major < 0) fail("outside pixel valid (read_outside)");
        cnt = cnt + 1;
        last = major;
      end
    end
    if (cnt == 0) fail("no valid after entering screen (prev_outside)");
    rd = 0;
    repeat (5) @(negedge clk);

    // prev_inside: after inside pixel, with no read, valid low
    start(0, 0, 6, 6);
    rd = 0;
    repeat (12) @(negedge clk);
    if (valid) fail("valid without read (prev_inside)");
    rd = 1;
    cnt = 0;
    for (i = 0; i < 200 && cnt < 7; i = i + 1) begin
      @(negedge clk);
      if (valid) cnt = cnt + 1;
    end
    rd = 0;
    if (cnt != 7) fail("diagonal count");

    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end
endmodule
