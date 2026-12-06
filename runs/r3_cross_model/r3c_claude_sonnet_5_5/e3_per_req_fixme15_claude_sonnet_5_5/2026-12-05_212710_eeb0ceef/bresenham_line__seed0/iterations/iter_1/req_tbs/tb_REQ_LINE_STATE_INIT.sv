module tb_REQ_LINE_STATE_INIT;
  reg clk = 0;
  reg rst = 1;
  reg signed [15:-16] p0x, p0y, p1x, p1y;
  reg draw = 0, rd = 0;
  wire busy, xmaj, valid;
  wire signed [15:0] major, minor;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xmaj), .major_o(major), .minor_o(minor), .valid_o(valid));

  always #5 clk = ~clk;

  function signed [31:0] fp(input integer v);
    fp = v <<< 16;
  endfunction

  task run(input integer x0, input integer y0, input integer x1, input integer y1,
           input exp_xmaj, input integer emaj, input integer emin, input exp_valid);
    integer i;
    reg found;
    begin
      rst = 1; draw = 0; rd = 0;
      repeat (3) @(posedge clk);
      #1 rst = 0;
      @(posedge clk); #1;
      p0x = fp(x0); p0y = fp(y0); p1x = fp(x1); p1y = fp(y1);
      draw = 1;
      @(posedge clk); #1;
      draw = 0;
      found = 0;
      for (i = 0; i < 8 && !found; i = i + 1) begin
        @(posedge clk); #1;
        if (busy && major == emaj && minor == emin) begin
          found = 1;
          if (xmaj !== exp_xmaj)
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_o wrong");
          if (valid !== exp_valid)
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] valid_o wrong for left pixel (%0d,%0d)", x0, y0);
        end
      end
      if (!found)
        $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] initial major/minor not loaded for (%0d,%0d)->(%0d,%0d)", x0, y0, x1, y1);
    end
  endtask

  initial begin
    p0x = 0; p0y = 0; p1x = 0; p1y = 0;
    run(10, 5, 40, 15, 1, 10, 5, 1);   // x major, inside
    run(5, 10, 15, 40, 0, 10, 5, 1);   // y major, inside
    run(-5, 5, 30, 10, 1, -5, 5, 0);   // x major, outside
    run(5, -10, 10, 30, 0, -10, 5, 0); // y major, outside
    $display("PASS: [REQ_LINE_STATE_INIT]");
    $finish;
  end
endmodule
