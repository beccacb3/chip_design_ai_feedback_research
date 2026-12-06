`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2;
  reg r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task automatic cyc;
    begin
      @(negedge clk);
    end
  endtask

  task automatic chk_reset_state(input [255:0] tag);
    begin
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] grants not deasserted (%0s) g=%b%b%b", tag, g0, g1, g2); end
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mux not selecting master 0 (%0s)", tag); end
    end
  endtask

  task automatic scen(input integer m);
    integer i;
    reg ok;
    begin
      // start from reset, then release with only master m requesting
      rst = 1; r0 = 0; r1 = 0; r2 = 0;
      cyc; cyc;
      rst = 0;
      r0 = (m == 0); r1 = (m == 1); r2 = (m == 2);
      ok = 0;
      for (i = 0; i < 8 && !ok; i = i + 1) begin
        cyc;
        if ((m == 0 && g0 === 1'b1) || (m == 1 && g1 === 1'b1) || (m == 2 && g2 === 1'b1)) ok = 1;
      end
      if (!ok) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] master %0d never granted before reset", m); end
      // assert reset while granted, request held
      rst = 1;
      cyc;
      chk_reset_state("reset with request held");
      cyc;
      chk_reset_state("reset held, request still active");
      // reset with no requests
      r0 = 0; r1 = 0; r2 = 0;
      cyc;
      chk_reset_state("reset no requests");
      // release with only req0: should enter REQ_0 and grant master 0
      rst = 0; r0 = 1;
      ok = 0;
      for (i = 0; i < 3 && !ok; i = i + 1) begin
        cyc;
        if (g0 === 1'b1) ok = 1;
      end
      if (!ok) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] not in REQ_0 after reset (m=%0d)", m); end
      if (g1 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] extra grant after reset"); end
      r0 = 0;
      cyc; cyc;
    end
  endtask

  integer k;
  initial begin
    rst = 1;
    a0 = 8'hA1; a1 = 8'hB2; a2 = 8'hC3;
    d0 = 8'h11; d1 = 8'h22; d2 = 8'h33;
    s0 = 1; s1 = 0; s2 = 1;
    w0 = 1; w1 = 1; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    cyc; cyc;
    chk_reset_state("initial reset");
    // all requests active during reset
    r0 = 1; r1 = 1; r2 = 1;
    cyc; cyc;
    chk_reset_state("reset all requests");
    for (k = 0; k < 3; k = k + 1) scen(k);
    // repeat with different master-0 values
    a0 = 8'h5A; d0 = 8'hA5; s0 = 0; w0 = 0;
    for (k = 0; k < 3; k = k + 1) scen(k);
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
    reg __req_done = 1'b0;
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", msg); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER1 =====
module tb_REQ_GRANT_MASTER1;
    reg __req_done = 1'b0;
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
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] %0s", msg); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;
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
      if (g0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 not asserted"); end
      if (ao !== ea) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o mismatch %h exp %h", ao, ea); end
      if (dout !== ed) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o mismatch %h exp %h", dout, ed); end
      if (so !== es) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch"); end
      if (wo !== ew) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst = 1;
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

  task automatic chk(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g1 !== 1'b1 || g0 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] grant not exclusive to master 1"); end
      if (ao !== ea)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o %h != %h", ao, ea); end
      if (dout !== ed)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o %h != %h", dout, ed); end
      if (so !== es)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o %b != %b", so, es); end
      if (wo !== ew)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o %b != %b", wo, ew); end
    end
  endtask

  integer i, k;
  reg [7:0] pa, pd;

  initial begin
    a0 = 8'hA0; d0 = 8'hD0; s0 = 1; w0 = 1; r0 = 0;
    a1 = 8'h11; d1 = 8'h22; s1 = 0; w1 = 0; r1 = 0;
    a2 = 8'hA2; d2 = 8'hD2; s2 = 1; w2 = 1; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    r1 = 1;
    k = 0;
    while (g1 !== 1'b1 && k < 10) begin
      @(negedge clk);
      k = k + 1;
    end
    if (g1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 never asserted"); end

    // Initial values: strobe 0, write 0
    chk(8'h11, 8'h22, 1'b0, 1'b0);

    // Strobe and write each toggled
    s1 = 1; #1; chk(8'h11, 8'h22, 1'b1, 1'b0);
    w1 = 1; #1; chk(8'h11, 8'h22, 1'b1, 1'b1);
    s1 = 0; #1; chk(8'h11, 8'h22, 1'b0, 1'b1);
    w1 = 0; #1; chk(8'h11, 8'h22, 1'b0, 1'b0);

    // Patterns with distinct data; other masters carry different values
    for (i = 0; i < 12; i = i + 1) begin
      pa = 8'h35 + i * 8'h1B;
      pd = 8'hC9 - i * 8'h0F;
      a1 = pa; d1 = pd; s1 = i[0]; w1 = i[1];
      a0 = ~pa; d0 = ~pd; s0 = ~i[0]; w0 = ~i[1];
      a2 = pa ^ 8'h5A; d2 = pd ^ 8'hA5; s2 = ~i[0]; w2 = ~i[1];
      @(negedge clk);
      chk(pa, pd, i[0], i[1]);
    end

    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
    reg __req_done = 1'b0;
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

  task automatic chk(input [7:0] a, input [7:0] d, input s, input w);
    begin
      if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not held"); end
      if (g0 !== 1'b0 || g1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] other grant asserted"); end
      if (ao !== a) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o %h exp %h", ao, a); end
      if (dout !== d) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o %h exp %h", dout, d); end
      if (so !== s) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o %b exp %b", so, s); end
      if (wo !== w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o %b exp %b", wo, w); end
    end
  endtask

  task automatic drive2(input [7:0] a, input [7:0] d, input s, input w);
    begin
      @(negedge clk);
      a2 = a; d2 = d; s2 = s; w2 = w;
      #1;
      chk(a, d, s, w);
    end
  endtask

  task automatic get_grant;
    integer n;
    begin
      n = 0;
      @(negedge clk);
      r2 = 1;
      while (g2 !== 1'b1 && n < 20) begin
        @(negedge clk);
        n = n + 1;
      end
      #1;
      if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 never asserted"); end
    end
  endtask

  integer i;
  initial begin
    a0 = 8'h11; d0 = 8'h22; s0 = 1; w0 = 1; r0 = 0;
    a1 = 8'h33; d1 = 8'h44; s1 = 1; w1 = 1; r1 = 0;
    a2 = 8'hA5; d2 = 8'h5A; s2 = 1; w2 = 1; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    get_grant();
    chk(8'hA5, 8'h5A, 1'b1, 1'b1);       // strobe + write
    drive2(8'hC3, 8'h3C, 1'b1, 1'b0);    // strobe, read
    drive2(8'h0F, 8'hF0, 1'b0, 1'b1);    // write, no strobe
    drive2(8'hFF, 8'h00, 1'b0, 1'b0);
    drive2(8'h00, 8'hFF, 1'b1, 1'b1);
    for (i = 0; i < 8; i = i + 1)
      drive2(8'h01 << i, ~(8'h01 << i), i[0], ~i[0]);

    // other masters change inputs, must not affect output
    @(negedge clk);
    a0 = 8'hDE; d0 = 8'hAD; s0 = 0; w0 = 0;
    a1 = 8'hBE; d1 = 8'hEF; s1 = 0; w1 = 0;
    #1;
    chk(8'h80, 8'h7F, 1'b1, 1'b0);

    // release and regrant
    @(negedge clk);
    r2 = 0;
    repeat (3) @(negedge clk);
    a2 = 8'h96; d2 = 8'h69; s2 = 1; w2 = 1;
    get_grant();
    chk(8'h96, 8'h69, 1'b1, 1'b1);

    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER1 u_REQ_GRANT_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
