module tb_REQ_GRANT_MASTER1;
  reg clk = 0;
  reg rst;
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

  task tick; @(negedge clk); endtask

  task chk_mux(input [7:0] a, input [7:0] d, input s, input w);
    if (ao !== a) fail("addr_o mismatch");
    if (dout !== d) fail("data_o mismatch");
    if (so !== s) fail("stb_o mismatch");
    if (wo !== w) fail("we_o mismatch");
  endtask

  task wait_g1;
    integer i;
    begin
      i = 0;
      while (g1 !== 1'b1 && i < 6) begin tick; i = i + 1; end
      if (g1 !== 1'b1) fail("gnt1 not asserted");
    end
  endtask

  task do_reset;
    begin
      r0 = 0; r1 = 0; r2 = 0;
      rst = 1; tick; tick; rst = 0;
      #1;
      if (g0 !== 0 || g1 !== 0 || g2 !== 0) fail("grants not cleared by reset");
    end
  endtask

  integer k;
  initial begin
    a0 = 8'h10; d0 = 8'h11; s0 = 0; w0 = 0;
    a1 = 8'hA1; d1 = 8'hB1; s1 = 1; w1 = 1;
    a2 = 8'h20; d2 = 8'h22; s2 = 1; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0; rst = 1;
    @(negedge clk);
    do_reset;
    tick; tick;
    if (g0 || g1 || g2) fail("spurious grant without request");

    // acquisition
    r1 = 1;
    wait_g1;
    if (g0 !== 0 || g2 !== 0) fail("grant not exclusive");
    chk_mux(8'hA1, 8'hB1, 1, 1);

    // retention with mux following inputs
    for (k = 0; k < 4; k = k + 1) begin
      a1 = 8'h30 + k; d1 = 8'h40 + k; s1 = k[0]; w1 = ~k[0];
      #1;
      chk_mux(a1, d1, s1, w1);
      tick;
      if (g1 !== 1 || g0 !== 0 || g2 !== 0) fail("grant lost while req1 held");
    end

    // contention: req2 and req0 asserted while granted
    r2 = 1; r0 = 1;
    for (k = 0; k < 6; k = k + 1) begin
      tick;
      if (g1 !== 1 || g0 !== 0 || g2 !== 0) fail("grant not retained under contention");
      chk_mux(a1, d1, s1, w1);
    end

    // release: req0 dropped, req2 still pending
    r0 = 0; r1 = 0;
    tick; tick;
    if (g1 !== 0) fail("gnt1 not deasserted after release");
    if (g0 !== 0) fail("unexpected gnt0 after release");
    // go to REQ_2 and grant master 2
    k = 0;
    while (g2 !== 1 && k < 6) begin tick; k = k + 1; end
    if (g2 !== 1) fail("gnt2 not granted after master1 release");
    if (g1 !== 0) fail("gnt1 still asserted");
    chk_mux(a2, d2, s2, w2);

    // second round: release with no other requests
    r2 = 0; tick; tick; tick;
    do_reset;
    r1 = 1; wait_g1;
    r1 = 0; tick; tick;
    if (g1 !== 0) fail("gnt1 not released (no contention)");

    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
endmodule
