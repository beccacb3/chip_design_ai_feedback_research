module tb_REQ_RESET;
  parameter PW = 16;
  parameter SW = 16;
  reg clk_i = 0;
  reg rst_i = 0;
  reg signed [PW-1:-SW] p0x, p0y, p1x, p1y;
  reg draw_line_i = 0;
  reg read_pixel_i = 0;
  wire busy_o, valid_o, x_major_o;
  wire signed [PW-1:0] major_o, minor_o;

  bresenham_line dut(.clk_i(clk_i), .rst_i(rst_i),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw_line_i), .read_pixel_i(read_pixel_i),
    .busy_o(busy_o), .x_major_o(x_major_o), .major_o(major_o),
    .minor_o(minor_o), .valid_o(valid_o));

  always #5 clk_i = ~clk_i;

  task chk_idle(input [255:0] tag);
    begin
      if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 %0s", tag);
      if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 %0s", tag);
      if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 %0s", tag);
    end
  endtask

  task start_line(input integer x0, input integer y0, input integer x1, input integer y1);
    begin
      @(negedge clk_i);
      p0x = x0 <<< SW; p0y = y0 <<< SW; p1x = x1 <<< SW; p1y = y1 <<< SW;
      draw_line_i = 1;
      @(negedge clk_i);
      draw_line_i = 0;
    end
  endtask

  task do_reset_check(input [255:0] tag);
    begin
      @(negedge clk_i);
      rst_i = 1;
      @(negedge clk_i);
      chk_idle(tag);
      @(negedge clk_i);
      chk_idle(tag);
      rst_i = 0;
      @(negedge clk_i);
      chk_idle(tag);
      repeat (3) @(negedge clk_i);
      chk_idle(tag);
    end
  endtask

  integer i;
  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    // initial reset
    rst_i = 1;
    repeat (3) @(negedge clk_i);
    chk_idle("initial");
    rst_i = 0;
    repeat (3) @(negedge clk_i);
    chk_idle("after release, no draw");

    // reset during active drawing (x-major) at several points
    for (i = 0; i < 4; i = i + 1) begin
      start_line(2, 1, 20, 9);
      read_pixel_i = 1;
      repeat (i * 2 + 1) @(negedge clk_i);
      if (i == 0 && busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] busy not set during draw");
      do_reset_check("mid-draw x-major");
      read_pixel_i = 0;
    end

    // y-major line, reset
    start_line(1, 2, 5, 25);
    read_pixel_i = 1;
    repeat (6) @(negedge clk_i);
    do_reset_check("mid-draw y-major");
    read_pixel_i = 0;

    // reset with draw_line_i asserted simultaneously
    @(negedge clk_i);
    p0x = 0; p0y = 0; p1x = 10 <<< SW; p1y = 3 <<< SW;
    draw_line_i = 1;
    rst_i = 1;
    @(negedge clk_i);
    chk_idle("reset with draw");
    draw_line_i = 0;
    rst_i = 0;
    repeat (3) @(negedge clk_i);
    chk_idle("after reset+draw");

    // normal operation after reset
    start_line(0, 0, 6, 2);
    read_pixel_i = 1;
    repeat (2) @(negedge clk_i);
    if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] busy not asserted after reset release draw");
    if (x_major_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] x_major not set for x-major line after reset");
    repeat (60) @(negedge clk_i);
    read_pixel_i = 0;
    if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] busy stuck after line completes");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
