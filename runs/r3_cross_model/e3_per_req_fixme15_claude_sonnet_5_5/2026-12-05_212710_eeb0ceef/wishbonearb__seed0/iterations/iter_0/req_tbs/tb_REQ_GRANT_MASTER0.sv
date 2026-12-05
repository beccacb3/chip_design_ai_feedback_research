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

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", m);
  endtask

  task tick;
    begin
      @(negedge clk);
      #1;
      if ((g0 + g1 + g2) > 1) fail("multiple grants");
    end
  endtask

  task chk_mux;
    begin
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0) fail("mux not master0");
    end
  endtask

  integer i, n;
  reg got;

  task acquire;
    begin
      got = 0;
      r0 = 1;
      for (i = 0; i < 6 && !got; i = i + 1) begin
        tick;
        if (g0 === 1'b1) got = 1;
      end
      if (!got) fail("gnt0 not asserted");
    end
  endtask

  task release_and_check;
    begin
      got = 0;
      r0 = 0;
      for (i = 0; i < 4 && !got; i = i + 1) begin
        tick;
        if (g0 === 1'b0) got = 1;
      end
      if (!got) fail("gnt0 not released");
    end
  endtask

  initial begin
    a0 = 8'h11; d0 = 8'h22; s0 = 1; w0 = 1;
    a1 = 8'hA1; d1 = 8'hB1; s1 = 0; w1 = 0;
    a2 = 8'hA2; d2 = 8'hB2; s2 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    @(negedge clk);
    repeat (3) tick;
    rst = 0;
    tick; tick;
    if (g0 !== 0 || g1 !== 0 || g2 !== 0) fail("grant without request");

    // acquisition
    acquire;
    chk_mux;

    // retention under contention
    r1 = 1; r2 = 1;
    for (n = 0; n < 8; n = n + 1) begin
      a0 = a0 + 8'h13; d0 = d0 ^ 8'h5A; s0 = n[0]; w0 = n[1];
      #1;
      tick;
      if (g0 !== 1'b1) fail("gnt0 lost under contention");
      if (g1 || g2) fail("other grant during gnt0");
      chk_mux;
    end

    // release: next goes to master 1
    release_and_check;
    got = 0;
    for (i = 0; i < 4 && !got; i = i + 1) begin
      if (g1 === 1'b1) got = 1;
      else tick;
    end
    if (!got) fail("gnt1 not granted after release");
    if (g2) fail("gnt2 granted before gnt1");
    if (g0) fail("gnt0 still high");

    // release others and re-acquire
    r1 = 0; r2 = 0;
    repeat (6) tick;
    if (g0 || g1 || g2) fail("grants not released");
    s0 = 1; w0 = 0; a0 = 8'hC3; d0 = 8'h3C;
    acquire;
    chk_mux;
    repeat (3) begin tick; if (g0 !== 1) fail("gnt0 not held"); end
    release_and_check;
    repeat (4) tick;
    if (g0) fail("gnt0 reasserted without req");

    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end
endmodule
