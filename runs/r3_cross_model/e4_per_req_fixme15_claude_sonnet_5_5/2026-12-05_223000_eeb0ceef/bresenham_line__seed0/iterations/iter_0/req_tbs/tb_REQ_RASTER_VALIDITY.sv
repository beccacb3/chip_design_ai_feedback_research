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
  integer cyc;
  reg signed [15:0] last_maj;
  reg have_last;

  task run_line(input integer ax, input integer ay, input integer bx, input integer by,
                input integer rdmode, input integer expect_all);
    integer t;
    begin
      nvalid = 0; have_last = 0;
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1; rd = (rdmode != 0);
      @(negedge clk);
      draw = 0;
      t = 0;
      while (t < 400 && !(t > 5 && !busy)) begin
        @(negedge clk);
        t = t + 1;
        if (valid === 1'bx) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid_o is X");
        if (valid) begin
          if (maj < 0 || mnr < 0)
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid asserted for outside pixel");
          if (rdmode == 0 && expect_all == 0 && have_last)
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid without read while prev inside");
          if (have_last && rdmode == 1 && (maj != last_maj + 1 && maj != last_maj - 1))
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] pixel sequence not contiguous");
          last_maj = maj;
          have_last = 1;
          nvalid = nvalid + 1;
        end
      end
      if (busy) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] timeout, still busy");
      if (rdmode == 1 && nvalid == 0)
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid pixels with read");
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // read_inside: all valid
    run_line(2, 2, 10, 6, 1, 1);
    // read_not_requested: inside, no read
    run_line(2, 2, 10, 6, 0, 0);
    // y major inside with read
    run_line(3, 1, 5, 9, 1, 1);
    // read_outside / prev_outside: starts outside
    run_line(-5, 3, 6, 3, 1, 1);
    run_line(-5, 3, 6, 3, 0, 1);
    run_line(3, -6, 3, 5, 1, 1);
    run_line(3, -6, 3, 5, 0, 1);
    // fully outside
    run_line(-9, -9, -2, -4, 1, 1);
    if (nvalid != 0)
      $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] valid for fully outside line");
    // prev_inside again after outside
    run_line(4, 4, 12, 8, 1, 1);
    $display("PASS: [REQ_RASTER_VALIDITY]");
    $finish;
  end
endmodule
