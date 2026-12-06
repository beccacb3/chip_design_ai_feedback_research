module tb_REQ_GRANT_MASTER1;
  reg clk = 0, rst = 1;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, r0, s1, w1, r1, s2, w2, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task fail(input [255:0] msg);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER1] %0s", msg);
  endtask

  task cyc(input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) @(negedge clk);
    end
  endtask

  task chk_mux(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (ao !== ea) fail("addr_o mismatch");
      if (dout !== ed) fail("data_o mismatch");
      if (so !== es) fail("stb_o mismatch");
      if (wo !== ew) fail("we_o mismatch");
    end
  endtask

  task do_reset;
    begin
      r0 = 0; r1 = 0; r2 = 0;
      rst = 1; cyc(3); rst = 0;
    end
  endtask

  integer k, t;
  initial begin
    a0 = 8'h10; d0 = 8'h11; s0 = 1; w0 = 0;
    a1 = 8'hA5; d1 = 8'h5A; s1 = 1; w1 = 1;
    a2 = 8'h30; d2 = 8'h33; s2 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    cyc(2);
    for (t = 0; t < 2; t = t + 1) begin
      do_reset;
      cyc(2);
      if (g0 !== 0 || g1 !== 0 || g2 !== 0) fail("grant without request");
      // acquisition
      r1 = 1;
      cyc(5);
      if (g1 !== 1) fail("gnt1 not asserted");
      if (g0 !== 0 || g2 !== 0) fail("other grants asserted");
      chk_mux(a1, d1, 1, 1);
      // change master1 inputs while granted
      a1 = 8'h77; d1 = 8'h88; s1 = 0; w1 = 0;
      cyc(1);
      chk_mux(8'h77, 8'h88, 0, 0);
      s1 = 1; w1 = 1;
      // contention
      r0 = 1; r2 = 1;
      for (k = 0; k < 6; k = k + 1) begin
        cyc(1);
        if (g1 !== 1) fail("gnt1 lost under contention");
        if (g0 !== 0 || g2 !== 0) fail("other grant under contention");
        chk_mux(8'h77, 8'h88, 1, 1);
      end
      // release
      r1 = 0;
      cyc(3);
      if (g1 !== 0) fail("gnt1 not deasserted");
      if (g0 !== 0) fail("master0 granted instead of master2 after release");
      if (g2 !== 1) fail("gnt2 not granted after release of master1");
      chk_mux(a2, d2, 0, 0);
      r0 = 0; r2 = 0;
      cyc(3);
      if (g1 !== 0) fail("gnt1 spurious");
    end
    // release with no contention
    do_reset;
    r1 = 1; cyc(5);
    if (g1 !== 1) fail("gnt1 not asserted (2)");
    r1 = 0; cyc(3);
    if (g1 !== 0 || g0 !== 0 || g2 !== 0) fail("grants not cleared after release");
    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
endmodule
