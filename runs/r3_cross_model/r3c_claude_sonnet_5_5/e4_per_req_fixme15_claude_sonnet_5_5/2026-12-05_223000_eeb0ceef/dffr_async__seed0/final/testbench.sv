`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  localparam SIZE = 8;
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task chk(input [SIZE-1:0] exp, input [255:0] what);
    begin
      if (q !== exp || so !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s q=%h so=%h exp=%h", what, q, so, exp); end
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

  task cap(input [SIZE-1:0] d, input [SIZE-1:0] s);
    begin
      @(negedge clk);
      din = d; si = s; se = 0; rst = 0;
      exp = d;
      @(posedge clk);
      #1;
      if (q !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%h expected %h (din=%h si=%h)", q, exp, d, s); end
      if (so !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so=%h expected %h", so, exp); end
    end
  endtask

  initial begin
    din = 0; si = 0; se = 0; rst = 0;
    #2 rst = 1;
    #2;
    if (q !== 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q not zero after reset"); end
    @(negedge clk);
    rst = 0;
    // nonzero then zero
    cap(8'hA5, 8'h5A);
    cap(8'h00, 8'hFF);
    // nonzero patterns
    cap(8'hFF, 8'h00);
    cap(8'h01, 8'hFE);
    cap(8'h80, 8'h7F);
    cap(8'h5A, 8'hA5);
    cap(8'h00, 8'h00);
    cap(8'h3C, 8'hC3);
    // distinct inputs, si complement
    for (i = 0; i < 40; i = i + 1) begin
      cap($random, $random);
    end
    // hold check: din change between edges must not alter q
    @(negedge clk);
    din = 8'h11; si = 8'h22; se = 0;
    @(posedge clk); #1;
    if (q !== 8'h11)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] capture 0x11 failed"); end
    @(negedge clk);
    din = 8'hEE;
    #2;
    if (q !== 8'h11)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q changed without clock edge"); end
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SCAN_CAPTURE =====
module tb_REQ_SCAN_CAPTURE;
    reg __req_done = 1'b0;
  localparam SZ = 8;
  reg [SZ-1:0] din, si;
  reg clk, rst, se;
  wire [SZ-1:0] q, so;
  reg [SZ-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SZ)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  always #5 clk = ~clk;

  task chk(input [SZ-1:0] e);
    begin
      if (q !== e) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q=%h expected %h", q, e); end
      if (so !== e) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so=%h expected %h", so, e); end
    end
  endtask

  // scan capture: drive at negedge, check after posedge
  task scan(input [SZ-1:0] s, input [SZ-1:0] d);
    begin
      @(negedge clk);
      se = 1; si = s; din = d;
      @(posedge clk);
      #1;
      exp = s;
      chk(exp);
    end
  endtask

  initial begin
    clk = 0; rst = 1; se = 1; si = 0; din = 0;
    #12;
    chk(0);
    @(negedge clk);
    rst = 0;

    // scan_nonzero then scan_zero
    scan(8'hA5, 8'h00);
    scan(8'h00, 8'hFF);
    scan(8'hFF, 8'h00);
    scan(8'h00, 8'h00);
    scan(8'h5A, 8'hA5);
    scan(8'h01, 8'hFE);
    scan(8'h80, 8'h7F);

    // distinct inputs with hold between edges
    scan(8'h3C, 8'hC3);
    @(negedge clk);
    si = 8'h11; din = 8'h22;
    #2 chk(8'h3C);
    se = 0;
    #2 chk(8'h3C);
    se = 1;

    // random phase
    for (i = 0; i < 30; i = i + 1)
      scan($random, $random);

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
