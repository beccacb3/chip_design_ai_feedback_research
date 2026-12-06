module tb_REQ_ASYNC_RESET;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task chk(input [SIZE-1:0] exp, input [255:0] what);
    begin
      if (q !== exp || so !== exp)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s q=%h so=%h exp=%h", what, q, so, exp);
    end
  endtask

  task load(input s, input [SIZE-1:0] d);
    begin
      rst = 0; se = s; din = d; si = d;
      clk = 0; #5; clk = 1; #5;
      chk(d, "load");
    end
  endtask

  task do_reset(input s, input ck, input [SIZE-1:0] v);
    begin
      load(s, v);
      se = s; din = ~v; si = ~v;
      clk = ck; #5;
      rst = 1; #1;
      chk(0, "reset not immediate");
      #10;
      chk(0, "reset hold");
      // clock edges during reset
      clk = 0; #5; clk = 1; #5; clk = 0; #5;
      chk(0, "clock during reset");
      rst = 0; #5;
      chk(0, "after release no clock");
      clk = 1; #5;
      chk(s ? si : din, "capture after reset");
      clk = 0; #5;
    end
  endtask

  initial begin
    din = 0; si = 0; se = 0; rst = 0; clk = 0;
    #5;
    do_reset(0, 0, 8'hA5); // clock low, normal
    do_reset(0, 1, 8'h5A); // clock high, normal
    do_reset(1, 0, 8'h3C); // clock low, scan
    do_reset(1, 1, 8'hC3); // clock high, scan
    do_reset(0, 0, 8'hFF);
    do_reset(1, 1, 8'hFF);
    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
