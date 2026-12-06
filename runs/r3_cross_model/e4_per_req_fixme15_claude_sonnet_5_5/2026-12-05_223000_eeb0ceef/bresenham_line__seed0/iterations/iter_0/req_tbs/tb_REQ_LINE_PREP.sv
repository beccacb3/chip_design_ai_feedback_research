module tb_REQ_LINE_PREP;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, valid, xm;
  wire signed [15:0] maj, min_;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(min_), .valid_o(valid));

  always #5 clk = ~clk;

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input bit exp_xm);
    integer t, npix;
    reg seen_busy;
    reg xm_seen;
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1; rd = 1;
      @(negedge clk);
      draw = 0;
      t = 0; npix = 0; seen_busy = 0; xm_seen = 0;
      while (t < 3000 && !(seen_busy && !busy)) begin
        @(posedge clk);
        #1;
        if (busy) begin
          seen_busy = 1;
          if (valid) begin
            npix = npix + 1;
            if (xm !== exp_xm)
              $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o wrong for (%0d,%0d)-(%0d,%0d) exp %0d got %b",
                     ax, ay, bx, by, exp_xm, xm);
            xm_seen = 1;
          end
        end
        t = t + 1;
      end
      if (!seen_busy)
        $fatal(1, "FAIL: [REQ_LINE_PREP] busy_o never asserted");
      if (t >= 3000)
        $fatal(1, "FAIL: [REQ_LINE_PREP] timeout, busy stuck");
      if (!xm_seen)
        $fatal(1, "FAIL: [REQ_LINE_PREP] no valid pixel observed");
      rd = 0;
      repeat (3) @(negedge clk);
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // x major
    run(0, 0, 10, 3, 1);
    run(2, 5, 20, 7, 1);
    run(10, 3, 0, 0, 1);
    run(0, 10, 12, 0, 1);
    // y major
    run(0, 0, 3, 10, 0);
    run(5, 2, 7, 20, 0);
    run(3, 10, 0, 0, 0);
    run(12, 0, 0, 10, 0);
    // equal axes
    run(0, 0, 5, 5, 0);
    run(5, 5, 0, 0, 0);
    run(0, 5, 5, 0, 0);
    run(2, 2, 10, 10, 0);

    $display("PASS: [REQ_LINE_PREP]");
    $finish;
  end
endmodule
