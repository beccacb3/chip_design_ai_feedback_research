module tb;
  parameter SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SIZE)) dut(.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task chk(input [127:0] tag);
    begin
      #1;
      if (q !== exp) $fatal(1, "FAIL: [%0s] q=%h exp=%h", tag, q, exp);
      if (so !== exp) $fatal(1, "FAIL: [%0s] so=%h exp=%h", tag, so, exp);
    end
  endtask

  // Clock one cycle starting from clk low; stimulus applied before the edge
  task cycle(input s, input [SIZE-1:0] d, input [SIZE-1:0] sv);
    begin
      clk = 0; se = s; din = d; si = sv;
      #5 clk = 1;
      exp = s ? sv : d;
      chk(s ? "REQ_SCAN_CAPTURE" : "REQ_NORMAL_CAPTURE");
      #4 clk = 0;
    end
  endtask

  task do_reset(input clkval, input s);
    begin
      clk = clkval; se = s; din = 8'hFF; si = 8'hFF;
      #3 rst = 1; exp = 0;
      chk("REQ_ASYNC_RESET");
      #3 rst = 0;
      chk("REQ_ASYNC_RESET");
      clk = 0;
      #2;
    end
  endtask

  initial begin
    rst = 0; clk = 0; se = 0; din = 0; si = 0; exp = 0;
    #5;
    // initialize via reset
    do_reset(0, 0);
    // normal capture
    cycle(0, 8'h00, 8'hFF);
    cycle(0, 8'hA5, 8'h3C);
    cycle(0, 8'h5A, 8'hC3);
    cycle(0, 8'hFF, 8'h00);
    // reset from nonzero state, all variants
    cycle(0, 8'h96, 8'h11);
    do_reset(0, 0);
    cycle(0, 8'h96, 8'h11);
    do_reset(1, 0);
    cycle(0, 8'h77, 8'h11);
    do_reset(0, 1);
    cycle(1, 8'h77, 8'h88);
    do_reset(1, 1);
    // scan capture
    cycle(1, 8'hFF, 8'h00);
    cycle(1, 8'h00, 8'hFF);
    cycle(1, 8'h12, 8'h34);
    cycle(1, 8'hAA, 8'h55);
    // alternate modes
    for (i = 0; i < 20; i = i + 1)
      cycle(i[0], (i*37+5) & 8'hFF, (i*91+17) & 8'hFF);
    // hold: q stable while clk low and inputs change
    din = 8'h0F; si = 8'hF0; #3 chk("REQ_NORMAL_CAPTURE");
    // reset held across clock edge
    rst = 1; exp = 0; #2 chk("REQ_ASYNC_RESET");
    se = 0; din = 8'hFF; #2 clk = 1; chk("REQ_ASYNC_RESET");
    #2 clk = 0; se = 1; si = 8'hEE; #2 clk = 1; chk("REQ_ASYNC_RESET");
    #2 clk = 0; rst = 0; #1 chk("REQ_ASYNC_RESET");
    cycle(1, 8'h01, 8'h02);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
