module tb_REQ_RASTER_VALIDITY;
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
      if (busy) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] busy stuck");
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
        if (maj < 0 || mino < 0) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid on outside pixel");
      end
    end
    if (cnt < 8) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] read_inside too few valid pixels");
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
    if (seen_valid != 0) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid without read while inside");
    // now request reads: valid should appear
    rd = 1;
    cnt = 0;
    for (i = 0; i < 60; i = i + 1) begin
      @(negedge clk);
      if (valid) cnt = cnt + 1;
    end
    if (cnt == 0) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid after read requested");
    wait_idle;
    rd = 0;
    repeat (3) @(negedge clk);

    // read_outside: fully outside line with reads
    rd = 1;
    start_line(-20, -15, -5, -9);
    for (i = 0; i < 80; i = i + 1) begin
      @(negedge clk);
      if (valid) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid for outside pixel with read");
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
        if (maj < 0 || mino < 0) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside valid on outside pixel");
      end
    end
    if (cnt == 0) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_outside no valid on entry");
    // prev_inside: after entry, no further valid without read
    if (cnt > 1) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] prev_inside valid without read");
    rd = 1;
    wait_idle;
    rd = 0;

    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end
endmodule
