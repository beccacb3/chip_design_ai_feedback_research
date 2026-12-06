module tb_REQ_GRANT_MASTER0;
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
    begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", msg);
    end
  endtask

  task cyc;
    begin
      @(posedge clk); #1;
    end
  endtask

  task chk_m0;
    begin
      if (g0 !== 1'b1) fail("gnt0 not asserted");
      if (g1 !== 1'b0 || g2 !== 1'b0) fail("other grant asserted with gnt0");
      if (ao !== a0) fail("addr_o not master0");
      if (dout !== d0) fail("data_o not master0");
      if (so !== s0) fail("stb_o not master0");
      if (wo !== w0) fail("we_o not master0");
    end
  endtask

  integer i, k;
  reg got;

  initial begin
    a0 = 8'hA5; d0 = 8'h5A; s0 = 1; w0 = 1; r0 = 0;
    a1 = 8'h11; d1 = 8'h22; s1 = 0; w1 = 0; r1 = 0;
    a2 = 8'h33; d2 = 8'h44; s2 = 0; w2 = 1; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // idle: no grants
    cyc; cyc;
    if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0) fail("grant asserted with no request");

    // acquisition (scan may take a few cycles)
    @(negedge clk);
    r0 = 1;
    got = 0;
    for (i = 0; i < 6 && !got; i = i + 1) begin
      cyc;
      if (g0 === 1'b1) got = 1;
    end
    if (!got) fail("gnt0 not granted after req0");
    chk_m0;

    // contention: others request, grant retained
    @(negedge clk);
    r1 = 1; r2 = 1; s1 = 1; s2 = 1;
    for (k = 0; k < 8; k = k + 1) begin
      cyc;
      chk_m0;
      @(negedge clk);
      a0 = a0 + 8'h13; d0 = d0 ^ 8'hFF; s0 = ~s0; w0 = ~w0;
      #2;
      chk_m0;
    end

    // release
    r0 = 0;
    got = 0;
    for (i = 0; i < 3 && !got; i = i + 1) begin
      cyc;
      if (g0 === 1'b0) got = 1;
    end
    if (!got) fail("gnt0 not deasserted after req0 release");
    // next should be master 1
    got = 0;
    for (i = 0; i < 4 && !got; i = i + 1) begin
      if (g1 === 1'b1) got = 1;
      else cyc;
    end
    if (!got) fail("did not transition to master 1 after release");
    if (g0 !== 1'b0 || g2 !== 1'b0) fail("extra grant after release");
    if (ao !== a1 || dout !== d1) fail("mux not master1 after release");

    // re-acquire after others drop
    @(negedge clk);
    r1 = 0; r2 = 0;
    repeat (4) cyc;
    if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0) fail("grants stuck after all released");
    @(negedge clk);
    r0 = 1;
    got = 0;
    for (i = 0; i < 6 && !got; i = i + 1) begin
      cyc;
      if (g0 === 1'b1) got = 1;
    end
    if (!got) fail("gnt0 not re-acquired");
    chk_m0;

    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end
endmodule
