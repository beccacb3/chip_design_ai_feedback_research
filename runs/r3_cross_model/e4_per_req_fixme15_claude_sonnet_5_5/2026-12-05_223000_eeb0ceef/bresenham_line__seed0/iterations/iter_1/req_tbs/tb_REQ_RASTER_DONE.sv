module tb_REQ_RASTER_DONE;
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
    $finish;
  end
endmodule
