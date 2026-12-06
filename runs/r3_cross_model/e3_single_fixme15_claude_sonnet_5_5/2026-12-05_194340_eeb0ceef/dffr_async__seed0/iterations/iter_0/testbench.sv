module tb;
  parameter SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task automatic chk(input [127:0] id, input [SIZE-1:0] e);
    begin
      if (q !== e) $fatal(1, "FAIL: [%0s] q=%h expected %h", id, q, e);
      if (so !== e) $fatal(1, "FAIL: [%0s] so=%h expected %h", id, so, e);
    end
  endtask

  // Clock pulse with stimulus applied before the edge
  task automatic pulse;
    begin
      #5 clk = 1;
      #5 clk = 0;
    end
  endtask

  task automatic do_reset_check(input c, input s);
    begin
      // load nonzero value first
      rst = 0; se = 0; din = {SIZE{1'b1}}; si = 0;
      pulse;
      chk("REQ_NORMAL_CAPTURE", {SIZE{1'b1}});
      se = s; din = {SIZE{1'b1}}; si = {SIZE{1'b1}};
      clk = c; #2;
      rst = 1; #1;
      chk("REQ_ASYNC_RESET", 0);
      #2;
      // clock edge while in reset keeps 0
      clk = 1; #2; clk = 0; #2;
      chk("REQ_ASYNC_RESET", 0);
      clk = 0;
      rst = 0; #2;
      chk("REQ_ASYNC_RESET", 0);
    end
  endtask

  task automatic cap(input s, input [SIZE-1:0] d, input [SIZE-1:0] sv);
    begin
      se = s; din = d; si = sv;
      pulse;
      exp = s ? sv : d;
      #1;
      if (s) chk("REQ_SCAN_CAPTURE", exp);
      else chk("REQ_NORMAL_CAPTURE", exp);
    end
  endtask

  integer i;
  initial begin
    clk = 0; rst = 1; se = 0; din = 0; si = 0;
    #5;
    chk("REQ_ASYNC_RESET", 0);
    rst = 0;
    do_reset_check(0, 0);
    do_reset_check(1, 0);
    do_reset_check(0, 1);
    do_reset_check(1, 1);
    clk = 0; #2;

    // normal
    cap(0, 0, {SIZE{1'b1}});
    cap(0, 8'hA5, 8'h00);
    cap(0, 8'h5A, 8'hFF);
    cap(0, 8'h3C, 8'hC3);
    // scan
    cap(1, 8'hFF, 0);
    cap(1, 8'h00, 8'h96);
    cap(1, 8'h11, 8'h69);
    cap(1, 8'hAA, 8'h0F);
    // random mix
    for (i = 0; i < 40; i = i + 1)
      cap($random, $random, $random);

    // reset after scan then recapture
    rst = 1; #1; chk("REQ_ASYNC_RESET", 0);
    #2 rst = 0;
    cap(0, 8'h77, 8'h88);
    cap(1, 8'h77, 8'h88);

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
