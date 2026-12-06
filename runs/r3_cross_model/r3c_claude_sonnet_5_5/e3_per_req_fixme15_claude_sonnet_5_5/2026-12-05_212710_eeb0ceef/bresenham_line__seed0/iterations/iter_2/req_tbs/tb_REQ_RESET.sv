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

  task check_idle(input [255:0] tag);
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

  task do_reset;
    begin
      @(negedge clk_i);
      rst_i = 1;
      @(posedge clk_i);
      @(negedge clk_i);
      check_idle("during reset");
      @(posedge clk_i);
      @(negedge clk_i);
      check_idle("during reset held");
      rst_i = 0;
    end
  endtask

  integer i;
  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    // initial reset
    do_reset;
    @(negedge clk_i);
    check_idle("after release");
    repeat (3) begin @(negedge clk_i); check_idle("idle stable"); end

    // reset mid-line (x major)
    start_line(1, 1, 20, 8);
    repeat (3) @(negedge clk_i);
    if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] busy_o not set while drawing");
    do_reset;
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge clk_i);
      check_idle("after mid-line reset");
    end

    // reset mid-line (y major, reading pixels)
    start_line(2, 2, 5, 25);
    read_pixel_i = 1;
    repeat (6) @(negedge clk_i);
    do_reset;
    read_pixel_i = 0;
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge clk_i);
      check_idle("after y-major reset");
    end

    // draw_line asserted during reset: must be ignored
    @(negedge clk_i);
    rst_i = 1;
    p0x = 0; p0y = 0; p1x = 10 <<< SW; p1y = 3 <<< SW;
    draw_line_i = 1;
    repeat (3) begin @(negedge clk_i); check_idle("draw during reset"); end
    draw_line_i = 0;
    rst_i = 0;
    repeat (3) begin @(negedge clk_i); check_idle("after draw during reset"); end

    // functional after reset
    start_line(0, 0, 4, 2);
    repeat (3) @(negedge clk_i);
    if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] no operation after reset release");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
