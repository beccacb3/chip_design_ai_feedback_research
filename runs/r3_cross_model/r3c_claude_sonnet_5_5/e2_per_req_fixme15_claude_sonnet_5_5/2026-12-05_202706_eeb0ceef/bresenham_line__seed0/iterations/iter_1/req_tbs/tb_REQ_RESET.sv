module tb_REQ_RESET;
  parameter PW = 16;
  parameter SW = 16;
  reg clk_i = 0;
  reg rst_i = 0;
  reg signed [PW-1:-SW] p0x = 0, p0y = 0, p1x = 0, p1y = 0;
  reg draw_line_i = 0, read_pixel_i = 0;
  wire busy_o, valid_o, x_major_o;
  wire signed [PW-1:0] major_o, minor_o;

  bresenham_line dut(.clk_i(clk_i), .rst_i(rst_i),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw_line_i), .read_pixel_i(read_pixel_i),
    .busy_o(busy_o), .x_major_o(x_major_o), .major_o(major_o),
    .minor_o(minor_o), .valid_o(valid_o));

  always #5 clk_i = ~clk_i;

  task tick; begin @(posedge clk_i); #1; end endtask

  task chk_idle(input [255:0] tag);
  begin
    if (busy_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 %0s", tag);
    if (valid_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 %0s", tag);
    if (x_major_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 %0s", tag);
  end
  endtask

  task start_line(input integer x0, input integer y0, input integer x1, input integer y1);
  begin
    p0x = x0 <<< SW; p0y = y0 <<< SW; p1x = x1 <<< SW; p1y = y1 <<< SW;
    draw_line_i = 1; tick; draw_line_i = 0;
  end
  endtask

  integer i, k;
  initial begin
    // initial reset
    rst_i = 1;
    tick; tick;
    chk_idle("initial reset");
    rst_i = 0;
    tick; tick;
    chk_idle("idle after release");

    // reset mid-line, at various delays
    for (k = 0; k < 6; k = k + 1) begin
      start_line(2, 3, 30, 12 + k);
      read_pixel_i = 1;
      for (i = 0; i < k; i = i + 1) tick;
      tick; tick;
      if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] DUT not busy before reset");
      rst_i = 1;
      tick;
      chk_idle("during reset");
      tick;
      chk_idle("during reset held");
      if (major_o !== 0 || minor_o !== 0)
        $fatal(1, "FAIL: [REQ_RESET] major/minor not cleared");
      rst_i = 0;
      read_pixel_i = 0;
      for (i = 0; i < 4; i = i + 1) begin
        tick;
        chk_idle("after release, no draw");
      end
    end

    // reset with draw_line_i high: should stay idle while reset asserted
    rst_i = 1;
    start_line(0, 0, 10, 20);
    tick;
    chk_idle("draw during reset");
    rst_i = 0;

    // after reset, y-major line works (FSM back to wait)
    tick; tick;
    start_line(0, 0, 3, 10);
    read_pixel_i = 1;
    for (i = 0; i < 4; i = i + 1) tick;
    if (busy_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] no busy after reset-release draw");
    read_pixel_i = 0;

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
