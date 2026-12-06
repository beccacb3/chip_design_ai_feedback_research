`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  parameter SIZE = 8;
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

  // Load a value via a clock pulse (clk ends low)
  task load(input s, input [SIZE-1:0] d);
    begin
      rst = 0; se = s;
      din = d; si = d;
      #5 clk = 1; #5 clk = 0; #1;
    end
  endtask

  integer i;
  initial begin
    clk = 0; rst = 0; se = 0; din = 0; si = 0;
    #10;
    for (i = 0; i < 4; i = i + 1) begin
      // reset_normal_mode / clock low
      load(0, {SIZE{1'b1}} ^ i);
      se = i[0]; din = 8'hA5; si = 8'h5A;
      rst = 1; #1;
      chk(0, "reset clock low normal/scan");
      #10; chk(0, "reset held clock low");
      rst = 0; #5;
      chk(0, "after release no clk");

      // reset_scan_mode, clock low
      load(1, 8'hC3);
      chk(8'hC3, "scan load");
      se = 1; rst = 1; #1;
      chk(0, "reset scan mode clk low");
      rst = 0; #4;

      // reset with clock high
      load(0, 8'h3C);
      chk(8'h3C, "normal load");
      clk = 1; #2;
      se = i[1]; din = 8'hFF; si = 8'hFF;
      rst = 1; #1;
      chk(0, "reset clock high");
      #3;
      // clock edge while reset asserted must stay 0
      clk = 0; #2; clk = 1; #2;
      chk(0, "clk edge during reset");
      clk = 0; #2;
      rst = 0; #2;
      chk(0, "after release");

      // reset in scan mode with clock high
      load(1, 8'h96);
      chk(8'h96, "scan load2");
      clk = 1; #2;
      se = 1; rst = 1; #1;
      chk(0, "reset scan clock high");
      clk = 0; #2; rst = 0; #2;
      chk(0, "after release 2");

      // normal operation resumes
      load(0, 8'h77);
      chk(8'h77, "resume normal");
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

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  always #5 clk = ~clk;

  task chk(input [SIZE-1:0] d, input [SIZE-1:0] s);
    begin
      @(negedge clk);
      din = d; si = s; se = 0; rst = 0;
      exp = d;
      @(posedge clk);
      #1;
      if (q !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%h expected %h", q, exp); end
      if (so !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so=%h expected %h", so, exp); end
      // change din after edge; q must hold
      din = ~d;
      #2;
      if (q !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q changed between clock edges"); end
      if (so !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so changed between clock edges"); end
    end
  endtask

  initial begin
    clk = 0; rst = 1; se = 0; din = 0; si = 0;
    #12;
    @(negedge clk);
    rst = 0;
    // normal_nonzero
    chk(8'hFF, 8'h00);
    // normal_zero after nonzero
    chk(8'h00, 8'hFF);
    chk(8'hA5, 8'h5A);
    chk(8'h5A, 8'hA5);
    chk(8'h00, 8'h00);
    // walking one
    for (i = 0; i < SIZE; i = i + 1) chk(8'h01 << i, ~(8'h01 << i));
    // normal_distinct_inputs: si differs from din
    chk(8'h3C, 8'hC3);
    chk(8'h81, 8'h7E);
    // random
    for (i = 0; i < 30; i = i + 1) chk($random, $random);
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
  reg [SIZE-1:0] exp;
  integer i;

  dffr_async #(.SIZE(SIZE)) dut(.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task chk(input [SIZE-1:0] e);
    begin
      if (q !== e) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q=%h expected %h", q, e); end
      if (so !== e) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so=%h expected %h", so, e); end
    end
  endtask

  task scan_capture(input [SIZE-1:0] s, input [SIZE-1:0] d);
    begin
      @(negedge clk);
      rst = 0; se = 1; si = s; din = d;
      #1 clk = 1;
      #1 chk(s);
      #3 clk = 0;
      // change inputs while clk low; q must hold
      si = ~s; din = ~d;
      #1 chk(s);
    end
  endtask

  initial begin
    clk = 0; rst = 0; se = 1; si = 0; din = 0;
    #2 rst = 1; #2 chk(0);
    rst = 0;
    // scan_nonzero
    scan_capture(8'hFF, 8'h00);
    scan_capture(8'hA5, 8'h5A);
    scan_capture(8'h5A, 8'hFF);
    // scan_zero with nonzero din after nonzero state
    scan_capture(8'h00, 8'hFF);
    scan_capture(8'h3C, 8'h00);
    scan_capture(8'h00, 8'h81);
    // distinct inputs
    for (i = 0; i < 20; i = i + 1)
      scan_capture((i*37+11) & 8'hFF, (i*91+200) & 8'hFF);
    // async reset then scan capture again
    scan_capture(8'hC3, 8'h3C);
    #1 rst = 1; #1 chk(0);
    // posedge with rst=1 and se=1: stays 0
    si = 8'hFF; din = 8'hFF;
    #1 clk = 1; #1 chk(0); #1 clk = 0;
    rst = 0;
    scan_capture(8'h77, 8'h88);
    scan_capture(8'h00, 8'h88);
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
