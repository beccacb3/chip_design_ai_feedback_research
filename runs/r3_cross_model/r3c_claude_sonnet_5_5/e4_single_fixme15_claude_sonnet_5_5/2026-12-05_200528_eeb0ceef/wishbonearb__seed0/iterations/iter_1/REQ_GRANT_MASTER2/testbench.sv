module tb;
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

  // Monitor: one-hot grants and mux follows grant
  always @(posedge clk) begin
    #4;
    if ((g0 + g1 + g2) > 1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] multiple grants");
    if (g0 && (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0))
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux mismatch");
    if (g1 && (ao !== a1 || dout !== d1 || so !== s1 || wo !== w1))
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] mux mismatch");
    if (g2 && (ao !== a2 || dout !== d2 || so !== s2 || wo !== w2))
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux mismatch");
  end

  task cyc(input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) @(negedge clk);
    end
  endtask

  function gm(input integer m);
    begin
      gm = (m == 0) ? g0 : (m == 1) ? g1 : g2;
    end
  endfunction

  task do_reset;
    begin
      rst = 1; cyc(2);
      if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_RESET] grant during reset");
      rst = 0;
    end
  endtask

  task idle;
    begin r0 = 0; r1 = 0; r2 = 0; cyc(4); end
  endtask

  task fail_gnt(input integer m, input integer kind);
    begin
      if (m == 0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] grant problem kind %0d", kind);
      else if (m == 1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] grant problem kind %0d", kind);
      else $fatal(1, "FAIL: [REQ_GRANT_MASTER2] grant problem kind %0d", kind);
    end
  endtask

  // Wait up to 6 cycles for grant of master m
  task wait_gnt(input integer m);
    integer i;
    reg ok;
    begin
      ok = 0;
      for (i = 0; i < 6 && !ok; i = i + 1) begin
        cyc(1);
        ok = gm(m);
      end
      if (!ok) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] master %0d not granted", m);
    end
  endtask

  task wait_rel(input integer m);
    integer i;
    reg h;
    begin
      h = 1;
      for (i = 0; i < 4 && h; i = i + 1) begin
        cyc(1);
        h = gm(m);
      end
      if (h) fail_gnt(m, 1);
    end
  endtask

  // Check only master m holds grant for n cycles
  task hold_chk(input integer m, input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) begin
        cyc(1);
        if (!gm(m)) fail_gnt(m, 2);
        if ((m != 0 && g0) || (m != 1 && g1) || (m != 2 && g2)) fail_gnt(m, 3);
      end
    end
  endtask

  task single(input integer m);
    begin
      do_reset;
      if (m == 0) r0 = 1; else if (m == 1) r1 = 1; else r2 = 1;
      wait_gnt(m);
      hold_chk(m, 5);
      if (m == 0) r0 = 0; else if (m == 1) r1 = 0; else r2 = 0;
      wait_rel(m);
    end
  endtask

  // Reset while a single master requests
  task reset_with_req(input integer m);
    begin
      r0 = (m == 0); r1 = (m == 1); r2 = (m == 2);
      rst = 1; cyc(2);
      if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_RESET] grant during reset, req master %0d", m);
      rst = 0;
      wait_gnt(m);
      hold_chk(m, 2);
      r0 = 0; r1 = 0; r2 = 0;
      wait_rel(m);
    end
  endtask

  // Wait for master m grant; fatal if a different master is granted first
  task wait_gnt_first(input integer m);
    integer i;
    reg ok;
    begin
      ok = 0;
      for (i = 0; i < 6 && !ok; i = i + 1) begin
        cyc(1);
        if ((m != 0 && g0) || (m != 1 && g1) || (m != 2 && g2))
          $fatal(1, "FAIL: [REQ_GRANT_MASTER2] wrong master granted instead of %0d after release", m);
        ok = gm(m);
      end
      if (!ok) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] master %0d not granted", m);
    end
  endtask

  integer k;
  initial begin
    a0 = 8'h11; a1 = 8'h22; a2 = 8'h33;
    d0 = 8'hA1; d1 = 8'hB2; d2 = 8'hC3;
    s0 = 1; s1 = 0; s2 = 1; w0 = 1; w1 = 0; w2 = 1;
    r0 = 0; r1 = 0; r2 = 0;
    cyc(3);
    do_reset;
    idle;
    if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant with no request");

    for (k = 0; k < 3; k = k + 1) single(k);

    // vary strobe/we data
    s1 = 1; w1 = 1; s0 = 0; w0 = 0; s2 = 0; w2 = 0;
    for (k = 0; k < 3; k = k + 1) single(k);

    // reset with each single request
    for (k = 0; k < 3; k = k + 1) reset_with_req(k);

    // reset with all requests active
    r0 = 1; r1 = 1; r2 = 1; rst = 1; cyc(2);
    if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_RESET] grant during reset with requests");
    rst = 0;

    // all requesting after reset: master 0 first, held
    wait_gnt(0);
    hold_chk(0, 4);
    r0 = 0;
    wait_rel(0);
    cyc(1);
    if (!g1) wait_gnt(1);
    hold_chk(1, 3);
    r1 = 0;
    wait_rel(1);
    wait_gnt(2);
    hold_chk(2, 3);
    r2 = 0;
    wait_rel(2);
    idle;
    if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] stray grant");

    // Master 2 retention under contention (req0/req1 asserted while holding)
    do_reset;
    s2 = 1; w2 = 1;
    r2 = 1;
    wait_gnt(2);
    hold_chk(2, 2);
    r0 = 1; r1 = 1;
    hold_chk(2, 4);
    // toggle contenders and change master 2 inputs while held
    for (k = 0; k < 4; k = k + 1) begin
      r0 = k[0]; r1 = ~k[0];
      a2 = 8'h40 + k; d2 = 8'h80 + k; s2 = k[1]; w2 = ~k[0];
      hold_chk(2, 2);
    end
    r0 = 1; r1 = 1;
    hold_chk(2, 3);
    // release under contention: next must be master 0 (REQ_2 -> REQ_0)
    r2 = 0;
    wait_rel(2);
    r0 = 1; r1 = 1;
    wait_gnt_first(0);
    hold_chk(0, 3);
    r0 = 0;
    wait_rel(0);
    wait_gnt(1);
    hold_chk(1, 2);
    r1 = 0;
    wait_rel(1);
    idle;
    if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stray grant after contention test");

    // Reach GNT_2 via contention: req1 and req2 first, then req0 arrives
    do_reset;
    a2 = 8'h5A; d2 = 8'hA5; s2 = 1; w2 = 1;
    r1 = 1; r2 = 1;
    wait_gnt(1);
    hold_chk(1, 3);
    r1 = 0;
    wait_rel(1);
    wait_gnt(2);
    r0 = 1;
    hold_chk(2, 5);
    r1 = 1;
    hold_chk(2, 3);
    r2 = 0;
    wait_rel(2);
    wait_gnt_first(0);
    hold_chk(0, 2);
    r0 = 0;
    wait_rel(0);
    wait_gnt(1);
    r1 = 0;
    wait_rel(1);
    idle;
    if (g0 || g1 || g2) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stray grant at end");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
