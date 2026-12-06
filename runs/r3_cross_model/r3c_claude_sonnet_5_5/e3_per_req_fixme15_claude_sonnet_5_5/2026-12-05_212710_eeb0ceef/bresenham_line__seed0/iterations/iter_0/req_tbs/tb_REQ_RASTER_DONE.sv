`timescale 1ns/1ps
module tb_REQ_RASTER_DONE;
  reg clk = 0;
  reg rst;
  reg signed [15:-16] x0, y0, x1, y1;
  reg draw, rd;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  task automatic fail(input [255:0] msg);
    $fatal(1, "FAIL: [REQ_RASTER_DONE] %0s", msg);
  endtask

  // Start a line (inputs in integer pixels)
  task automatic start_line(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
    end
  endtask

  // Run to completion; hold_off cycles with rd low first
  task automatic run_line(input integer ax, input integer ay, input integer bx, input integer by,
                          input integer hold_off, input integer maxpix);
    integer cnt, cyc, i;
    reg done;
    begin
      start_line(ax, ay, bx, by);
      rd = 0;
      cnt = 0; cyc = 0; done = 0;
      if (hold_off > 0) begin
        for (i = 0; i < hold_off; i = i + 1) begin
          @(negedge clk);
          if (!busy) fail("busy dropped before reading pixels");
        end
      end
      rd = 1;
      while (!done && cyc < 500) begin
        @(negedge clk);
        cyc = cyc + 1;
        if (busy === 1'b0) done = 1;
        else if (valid === 1'b1) cnt = cnt + 1;
      end
      if (!done) fail("busy_o never deasserted");
      if (valid !== 1'b0) fail("valid_o not cleared when busy deasserted");
      if (cnt > maxpix) fail("too many pixels before completion");
      for (i = 0; i < 6; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b0) fail("busy_o reasserted after completion");
        if (valid !== 1'b0) fail("valid_o asserted after completion");
      end
      rd = 0;
    end
  endtask

  initial begin
    rst = 1; draw = 0; rd = 0;
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    if (busy !== 1'b0) fail("busy high after reset");

    // line_complete: reading continuously
    run_line(0, 0, 5, 2, 0, 6);
    // back in wait: new line accepted (y major)
    run_line(1, 1, 3, 8, 0, 8);
    // reverse direction
    run_line(6, 5, 1, 3, 0, 6);

    // line_complete_no_read: delay reads
    run_line(0, 0, 4, 4, 10, 5);
    run_line(2, 7, 2, 2, 8, 6);
    // single-point line
    run_line(3, 3, 3, 3, 0, 1);

    $display("PASS: [REQ_RASTER_DONE]");
    $finish;
  end
endmodule
