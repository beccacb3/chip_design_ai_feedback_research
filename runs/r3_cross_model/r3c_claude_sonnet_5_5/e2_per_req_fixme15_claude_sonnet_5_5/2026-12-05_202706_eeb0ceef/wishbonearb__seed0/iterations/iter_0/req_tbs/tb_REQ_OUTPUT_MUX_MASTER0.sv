`timescale 1ns/1ps
module tb_REQ_OUTPUT_MUX_MASTER0;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, s1, w1, s2, w2;
  reg r0, r1, r2;
  wire g0, g1, g2;
  wire [7:0] ao, dout;
  wire so, wo;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task automatic check(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g0 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 not asserted");
      if (ao !== ea) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o mismatch %h exp %h", ao, ea);
      if (dout !== ed) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o mismatch %h exp %h", dout, ed);
      if (so !== es) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch");
      if (wo !== ew) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch");
    end
  endtask

  task automatic run(input [7:0] ea, input [7:0] ed, input es, input ew);
    integer i;
    begin
      @(negedge clk);
      r0 = 0; r1 = 0; r2 = 0;
      repeat (4) @(negedge clk);
      a0 = ea; d0 = ed; s0 = es; w0 = ew;
      a1 = ~ea; d1 = ~ed; s1 = ~es; w1 = ~ew;
      a2 = ea ^ 8'h5A; d2 = ed ^ 8'hA5; s2 = ~es; w2 = ~ew;
      r0 = 1;
      i = 0;
      while (g0 !== 1'b1 && i < 20) begin @(negedge clk); i = i + 1; end
      #1;
      check(ea, ed, es, ew);
      // change inputs while granted: still follows master 0
      @(negedge clk);
      a0 = ~ea; d0 = ~ed; s0 = ~es; w0 = ~ew;
      #1;
      check(~ea, ~ed, ~es, ~ew);
      @(negedge clk);
      #1;
      check(~ea, ~ed, ~es, ~ew);
    end
  endtask

  initial begin
    rst = 1; r0 = 0; r1 = 0; r2 = 0;
    a0 = 0; d0 = 0; s0 = 0; w0 = 0;
    a1 = 0; d1 = 0; s1 = 0; w1 = 0;
    a2 = 0; d2 = 0; s2 = 0; w2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    run(8'h3C, 8'hC3, 1'b0, 1'b0); // basic
    run(8'hA1, 8'h5E, 1'b1, 1'b0); // with strobe
    run(8'h12, 8'h34, 1'b1, 1'b1); // write
    run(8'hFF, 8'h00, 1'b1, 1'b1);
    run(8'h00, 8'hFF, 1'b0, 1'b1);
    run(8'h55, 8'hAA, 1'b1, 1'b0);

    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    $finish;
  end
endmodule
