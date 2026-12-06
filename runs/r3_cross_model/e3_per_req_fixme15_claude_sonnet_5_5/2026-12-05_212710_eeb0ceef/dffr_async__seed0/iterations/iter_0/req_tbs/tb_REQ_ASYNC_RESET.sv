module tb_REQ_ASYNC_RESET;
  parameter SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task automatic chk(input [SIZE-1:0] exp, input [255:0] tag);
    begin
      if (q !== exp) $fatal(1, "FAIL: [REQ_ASYNC_RESET] q mismatch %0s q=%h exp=%h", tag, q, exp);
      if (so !== exp) $fatal(1, "FAIL: [REQ_ASYNC_RESET] so mismatch %0s so=%h exp=%h", tag, so, exp);
    end
  endtask

  // load a value via a clock pulse (rst low), clk ends low
  task automatic load(input s, input [SIZE-1:0] d, input [SIZE-1:0] sv);
    begin
      rst = 0; se = s; din = d; si = sv;
      #5 clk = 1; #5 clk = 0; #1;
    end
  endtask

  integer i;
  initial begin
    clk = 0; rst = 0; se = 0; din = 0; si = 0;
    #5;
    // initial reset
    rst = 1; #1; chk(0, "init");
    rst = 0; #4;

    // reset_clock_low, normal mode
    load(0, 8'hA5, 8'h3C);
    chk(8'hA5, "load normal");
    rst = 1; #1; chk(0, "reset clk low normal");
    #10; chk(0, "reset held");
    rst = 0; #4;

    // reset_clock_low, scan mode
    load(1, 8'hA5, 8'h3C);
    chk(8'h3C, "load scan");
    se = 1; rst = 1; #1; chk(0, "reset clk low scan");
    rst = 0; #4;

    // reset_clock_high, normal mode
    load(0, 8'hF0, 8'h0F);
    chk(8'hF0, "load normal2");
    clk = 1; #2; rst = 1; #1; chk(0, "reset clk high normal");
    #5; clk = 0; #5; chk(0, "after clk fall");
    rst = 0; #4;

    // reset_clock_high, scan mode
    load(1, 8'hF0, 8'h69);
    chk(8'h69, "load scan2");
    se = 1; clk = 1; #2; rst = 1; #1; chk(0, "reset clk high scan");
    clk = 0; #5;
    chk(0, "after clk fall scan");
    rst = 0; #4;

    // clock edges while reset asserted must keep 0
    for (i = 0; i < 4; i = i + 1) begin
      se = i[0]; din = 8'hFF; si = 8'hFF;
      rst = 1; #1;
      #5 clk = 1; #1; chk(0, "clk edge in reset");
      #4 clk = 0; #1; chk(0, "clk low in reset");
      rst = 0; #4;
      load(i[0], 8'h55, 8'hAA);
      chk(i[0] ? 8'hAA : 8'h55, "reload");
      rst = 1; #1; chk(0, "reset after reload");
      rst = 0; #4;
    end

    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
