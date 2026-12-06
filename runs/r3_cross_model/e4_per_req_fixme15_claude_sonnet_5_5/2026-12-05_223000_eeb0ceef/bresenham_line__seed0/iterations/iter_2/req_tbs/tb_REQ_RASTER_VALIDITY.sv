module tb_REQ_RASTER_VALIDITY;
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
      if (valid === 1'bx) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o is X");
      if (valid === 1'b1) begin
        if (maj < 0 || mnr < 0)
          $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid asserted for outside pixel");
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
      if (busy) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] timeout, still busy with read held");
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
      if (nvalid < 3) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid pixels with read (read_inside)");
      rd = 0;
      step; step; // flush registered valid
      for (i = 0; i < 6; i = i + 1) begin
        step;
        if (valid !== 1'b0)
          $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid without read while prev inside");
        if (busy !== 1'b1)
          $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] line ended without reads (read_not_requested)");
      end
      // resume reading
      nvalid = 0;
      rd = 1;
      step; step;
      if (nvalid == 0 && busy)
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid after read resumed");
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
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] stalled on outside pixels without read (prev_outside)");
      finish_line;
      if (nvalid == 0)
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid pixels for line entering screen");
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
      if (busy) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] outside line did not finish");
      if (nvalid != 0)
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid for fully outside line (read_outside)");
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
    $finish;
  end
endmodule
