`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  parameter SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task automatic chk(input [SIZE-1:0] exp, input [255:0] tag);
    begin
      if (q !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] q mismatch %0s q=%h exp=%h", tag, q, exp); end
      if (so !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] so mismatch %0s so=%h exp=%h", tag, so, exp); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q),
                                 .se(se), .si(si), .so(so));

  initial clk = 0;
  always #5 clk = ~clk;

  task chk(input [SIZE-1:0] d, input [SIZE-1:0] s);
    begin
      @(negedge clk);
      din = d; si = s; se = 0; rst = 0;
      @(posedge clk);
      exp = d;
      #1;
      if (q !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%h expected %h", q, exp); end
      if (so !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so=%h expected %h", so, exp); end
      // hold check: change din between edges
      @(negedge clk);
      din = ~d;
      #1;
      if (q !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q changed without clock edge"); end
    end
  endtask

  initial begin
    din = 0; si = 0; se = 0; rst = 0;
    #2 rst = 1;
    #2 rst = 0;
    @(negedge clk);
    // initial reset to known state
    rst = 1; #1;
    rst = 0;
    // normal_zero
    chk(8'h00, 8'hFF);
    // normal_nonzero
    chk(8'hA5, 8'h00);
    chk(8'hFF, 8'h00);
    chk(8'h00, 8'hFF);
    // normal_distinct_inputs
    chk(8'h5A, 8'hA5);
    chk(8'h3C, 8'hC3);
    for (i = 0; i < 8; i = i + 1)
      chk(8'h01 << i, ~(8'h01 << i));
    for (i = 0; i < 20; i = i + 1)
      chk($random, $random);
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SCAN_CAPTURE =====
module tb_REQ_SCAN_CAPTURE;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  integer i;
  reg [SIZE-1:0] exp;

  dffr_async #(.SIZE(SIZE)) dut(.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  initial clk = 0;
  always #5 clk = ~clk;

  task automatic scan(input [SIZE-1:0] s, input [SIZE-1:0] d);
    begin
      @(negedge clk);
      se = 1; si = s; din = d;
      @(posedge clk);
      #1;
      if (q !== s) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q=%h expected si=%h (din=%h)", q, s, d); end
      if (so !== q) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so=%h != q=%h", so, q); end
      exp = s;
    end
  endtask

  initial begin
    rst = 0; se = 0; din = 0; si = 0;
    #1 rst = 1;
    #2 rst = 0;
    // scan_nonzero then scan_zero
    scan(8'hFF, 8'h00);
    scan(8'h00, 8'hFF);
    scan(8'hA5, 8'h5A);
    scan(8'h00, 8'h00);
    scan(8'h5A, 8'hA5);
    scan(8'h00, 8'h3C);
    for (i = 0; i < SIZE; i = i + 1)
      scan(8'h01 << i, ~(8'h01 << i));
    // distinct inputs random
    for (i = 0; i < 40; i = i + 1)
      scan($random, $random);
    // hold between clock edges: no change without clk edge
    @(negedge clk);
    se = 0; din = 8'h77;
    @(posedge clk); #1;
    if (q !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] din capture with se=0 failed"); end
    @(negedge clk);
    se = 1; si = 8'hC3;
    #1;
    if (q !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q changed without clock edge"); end
    @(posedge clk); #1;
    if (q !== 8'hC3 || so !== 8'hC3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan after normal mode failed"); end
    $display("PASS: [REQ_SCAN_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module dffr_async_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_NORMAL_CAPTURE u_REQ_NORMAL_CAPTURE();
    tb_REQ_SCAN_CAPTURE u_REQ_SCAN_CAPTURE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_NORMAL_CAPTURE.__req_done && u_REQ_SCAN_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
