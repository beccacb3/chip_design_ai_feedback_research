module tb_REQ_RASTER_DONE;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xm, valid;
  wire signed [15:0] maj, min;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(min), .valid_o(valid));

  always #5 clk = ~clk;

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_RASTER_DONE] %0s", msg);
    end
  endtask

  task start_line(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
    end
  endtask

  // wait for busy to fall, with read held as given
  task wait_done(input integer maxc, input reg rdval);
    integer i;
    reg done;
    begin
      done = 0;
      rd = rdval;
      for (i = 0; i < maxc && !done; i = i + 1) begin
        @(negedge clk);
        if (!busy) done = 1;
      end
      if (!done) fail("busy_o never deasserted");
      if (valid !== 1'b0) fail("valid_o not cleared when busy_o deasserted");
    end
  endtask

  task check_idle(input integer n);
    integer i;
    begin
      rd = 0;
      for (i = 0; i < n; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b0) fail("busy_o not low in wait_state");
        if (valid !== 1'b0) fail("valid_o not low in wait_state");
      end
    end
  endtask

  task line_complete(input integer ax, input integer ay, input integer bx, input integer by);
    integer i;
    reg seen;
    begin
      rd = 1;
      start_line(ax, ay, bx, by);
      seen = busy;
      for (i = 0; i < 3 && !seen; i = i + 1) begin
        @(negedge clk);
        if (busy) seen = 1;
      end
      if (!seen) fail("busy_o did not assert after draw_line_i");
      wait_done(200, 1);
      check_idle(6);
    end
  endtask

  task line_no_read(input integer ax, input integer ay, input integer bx, input integer by);
    integer i;
    begin
      rd = 0;
      start_line(ax, ay, bx, by);
      for (i = 0; i < 20; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b1) fail("busy_o dropped before pixels were read");
      end
      wait_done(200, 1);
      check_idle(6);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    check_idle(3);

    line_complete(0, 0, 3, 1);
    line_complete(0, 0, 1, 4);
    line_complete(5, 5, 5, 5);
    line_complete(4, 3, 0, 0);
    line_no_read(0, 0, 3, 1);
    line_no_read(0, 0, 2, 5);
    // back to back after completion
    line_complete(1, 1, 6, 3);

    $display("PASS: [REQ_RASTER_DONE]");
    $finish;
  end
endmodule
