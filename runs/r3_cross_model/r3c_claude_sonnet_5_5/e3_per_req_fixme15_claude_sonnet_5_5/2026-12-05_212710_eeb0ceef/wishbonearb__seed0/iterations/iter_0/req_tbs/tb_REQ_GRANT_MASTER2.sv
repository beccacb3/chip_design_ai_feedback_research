module tb_REQ_GRANT_MASTER2;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %0s", msg);
    end
  endtask

  task check_m2_outputs;
    begin
      if (ao !== a2) fail("addr_o not master2");
      if (dout !== d2) fail("data_o not master2");
      if (so !== s2) fail("stb_o not master2");
      if (wo !== w2) fail("we_o not master2");
    end
  endtask

  task wait_gnt2;
    integer i;
    reg found;
    begin
      found = 0;
      for (i = 0; i < 10 && !found; i = i + 1) begin
        @(negedge clk);
        if (g2 === 1'b1) found = 1;
      end
      if (!found) fail("gnt2 not asserted");
    end
  endtask

  task acquire_and_hold(input contend);
    integer i;
    begin
      r0 = 0; r1 = 0; r2 = 1;
      wait_gnt2;
      if (g0 !== 0 || g1 !== 0) fail("other grants with gnt2");
      check_m2_outputs;
      if (contend) begin r0 = 1; r1 = 1; end
      for (i = 0; i < 6; i = i + 1) begin
        a2 = a2 + 8'h13; d2 = d2 ^ 8'h5A; s2 = ~s2; w2 = ~w2;
        @(negedge clk);
        if (g2 !== 1) fail("gnt2 not held");
        if (g0 !== 0 || g1 !== 0) fail("other grant during hold");
        check_m2_outputs;
      end
    end
  endtask

  task release_and_check;
    integer i;
    reg found;
    begin
      r2 = 0;
      found = 0;
      for (i = 0; i < 4 && !found; i = i + 1) begin
        @(negedge clk);
        if (g2 === 0) found = 1;
      end
      if (!found) fail("gnt2 not deasserted");
    end
  endtask

  integer k;
  initial begin
    rst = 1; r0 = 0; r1 = 0; r2 = 0;
    a0 = 8'h11; a1 = 8'h22; a2 = 8'h33;
    d0 = 8'hA0; d1 = 8'hB1; d2 = 8'hC2;
    s0 = 1; s1 = 1; s2 = 1; w0 = 0; w1 = 0; w2 = 1;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);

    // Uncontended
    acquire_and_hold(0);
    release_and_check;
    if (g0 !== 0 || g1 !== 0) fail("spurious grant after release");
    r2 = 0;
    repeat (4) @(negedge clk);
    if (g0 || g1 || g2) fail("grants not idle");

    // Contended: req0 and req1 pending, then release req2
    acquire_and_hold(1);
    r2 = 0;
    @(negedge clk);
    if (g2 !== 0) fail("gnt2 not released under contention");
    if (g1 !== 0) fail("gnt1 asserted right after release (expected REQ_0 next)");
    for (k = 0; k < 4; k = k + 1) @(negedge clk);
    if (g0 !== 1) fail("master0 not granted after master2 release");
    if (g1 !== 0 || g2 !== 0) fail("extra grants after release");
    r0 = 0; r1 = 0;
    repeat (6) @(negedge clk);
    if (g0 || g1 || g2) fail("grants not idle at end");

    // Re-acquire
    acquire_and_hold(0);
    release_and_check;

    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end
endmodule
