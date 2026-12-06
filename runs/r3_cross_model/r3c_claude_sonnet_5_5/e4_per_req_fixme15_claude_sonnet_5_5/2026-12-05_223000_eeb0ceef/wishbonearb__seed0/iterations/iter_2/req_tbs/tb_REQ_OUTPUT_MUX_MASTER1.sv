module tb_REQ_OUTPUT_MUX_MASTER1;
  reg clk = 0, rst = 1;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task chk(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g1 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not asserted");
      if (g0 !== 1'b0 || g2 !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] other grants asserted");
      if (ao !== ea) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o %h exp %h", ao, ea);
      if (dout !== ed) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o %h exp %h", dout, ed);
      if (so !== es) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch");
      if (wo !== ew) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch");
    end
  endtask

  task run(input [7:0] ea, input [7:0] ed, input es, input ew);
    integer n;
    begin
      @(negedge clk);
      a1 = ea; d1 = ed; s1 = es; w1 = ew;
      a0 = ~ea; d0 = ~ed; s0 = ~es; w0 = ~ew;
      a2 = ea ^ 8'h5A; d2 = ed ^ 8'hA5; s2 = ~es; w2 = ~ew;
      r0 = 0; r2 = 0; r1 = 1;
      n = 0;
      while (g1 !== 1'b1 && n < 20) begin @(negedge clk); n = n + 1; end
      if (g1 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 never asserted");
      #1;
      chk(ea, ed, es, ew);
      // change inputs while granted
      @(negedge clk);
      a1 = ~ea; d1 = ~ed; s1 = ~es; w1 = ~ew;
      #1;
      chk(~ea, ~ed, ~es, ~ew);
      @(negedge clk);
      chk(~ea, ~ed, ~es, ~ew);
      // release
      r1 = 0;
      repeat (6) @(negedge clk);
      if (g1 !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not released");
    end
  endtask

  integer i;
  initial begin
    a0=0; a1=0; a2=0; d0=0; d1=0; d2=0;
    s0=0; s1=0; s2=0; w0=0; w1=0; w2=0; r0=0; r1=0; r2=0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    run(8'hA1, 8'h3C, 1, 0);
    run(8'h12, 8'h34, 1, 1);
    run(8'hFF, 8'h00, 0, 1);
    run(8'h00, 8'hFF, 0, 0);
    for (i = 0; i < 8; i = i + 1)
      run(8'h11 * i + 8'h07, 8'h1F * i + 8'h83, i[0], i[1]);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end
endmodule
