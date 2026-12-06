`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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

  task check_reset(input [255:0] name);
    begin
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] grants not deasserted: %b%b%b (%0s)", g0, g1, g2, name); end
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mux not selecting master 0 (%0s)", name); end
    end
  endtask

  // Bring master m into grant, then reset while req held.
  task run_case(input integer m);
    begin
      @(negedge clk);
      rst = 0; r0 = (m==0); r1 = (m==1); r2 = (m==2);
      repeat (5) @(negedge clk);
      // Assert reset with request still held
      rst = 1;
      @(negedge clk);
      @(negedge clk);
      check_reset("reset with request");
      @(negedge clk);
      check_reset("reset held");
      // Release reset with no requests: stay idle
      r0 = 0; r1 = 0; r2 = 0;
      @(negedge clk);
      rst = 0;
      repeat (3) @(negedge clk);
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] grant asserted without request after reset"); end
    end
  endtask

  integer m;
  initial begin
    a0 = 8'hA0; a1 = 8'hA1; a2 = 8'hA2;
    d0 = 8'h10; d1 = 8'h21; d2 = 8'h32;
    s0 = 1; s1 = 0; s2 = 1;
    w0 = 1; w1 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    rst = 1;
    repeat (2) @(negedge clk);
    @(negedge clk);
    check_reset("reset_active");
    @(negedge clk);
    check_reset("reset_active again");
    for (m = 0; m < 3; m = m + 1) run_case(m);

    // After reset, REQ_0 state: only req0 asserted must be granted to master 0
    rst = 1;
    @(negedge clk); @(negedge clk);
    check_reset("final reset");
    rst = 0; r0 = 1;
    repeat (3) @(negedge clk);
    if (g0 !== 1'b1 || g1 !== 1'b0 || g2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] master 0 not granted after reset (REQ_0 state)"); end
    if (ao !== a0 || dout !== d0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mux not master 0 on grant"); end

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_REQUEST_STATE_TRANSITIONS =====
module tb_REQ_REQUEST_STATE_TRANSITIONS;
    reg __req_done = 1'b0;
  reg clk=0, rst=1;
  reg [7:0] a0=8'h11,a1=8'h22,a2=8'h33,d0=8'hA1,d1=8'hB2,d2=8'hC3;
  reg s0=1,s1=0,s2=1,w0=1,w1=0,w2=1;
  reg r0=0,r1=0,r2=0;
  wire g0,g1,g2,so,wo;
  wire [7:0] ao,dout;
  wishboneArb dut(.clk(clk),.rst(rst),.addr0_i(a0),.data0_i(d0),.stb0_i(s0),.we0_i(w0),.req0(r0),.gnt0(g0),
    .addr1_i(a1),.data1_i(d1),.stb1_i(s1),.we1_i(w1),.req1(r1),.gnt1(g1),
    .addr2_i(a2),.data2_i(d2),.stb2_i(s2),.we2_i(w2),.req2(r2),.gnt2(g2),
    .addr_o(ao),.data_o(dout),.stb_o(so),.we_o(wo));
  always #5 clk=~clk;

  task fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s", m); end
  endtask

  task tick; begin @(posedge clk); #1; end endtask

  task chk_onehot;
    begin
      if (({1'b0,g0}+{1'b0,g1}+{1'b0,g2}) > 2'd1) fail("grant not one-hot");
    end
  endtask

  task do_reset;
    begin
      rst=1; r0=0; r1=0; r2=0;
      tick; tick;
      rst=0;
      #1;
      if (g0||g1||g2) fail("grant after reset");
    end
  endtask

  // wait up to 4 cycles for the expected grant
  task wait_gnt(input integer who);
    integer i; reg got;
    begin
      got=0;
      for (i=0;i<4 && !got;i=i+1) begin
        tick; chk_onehot;
        case (who)
          0: got=g0;
          1: got=g1;
          default: got=g2;
        endcase
      end
      if (!got) fail("expected grant not asserted");
      if (who==0 && !(g0&&!g1&&!g2)) fail("g0 exclusivity");
      if (who==1 && !(g1&&!g0&&!g2)) fail("g1 exclusivity");
      if (who==2 && !(g2&&!g0&&!g1)) fail("g2 exclusivity");
      #1;
      case (who)
        0: if (ao!==a0 || dout!==d0 || so!==s0 || wo!==w0) fail("mux m0");
        1: if (ao!==a1 || dout!==d1 || so!==s1 || wo!==w1) fail("mux m1");
        default: if (ao!==a2 || dout!==d2 || so!==s2 || wo!==w2) fail("mux m2");
      endcase
    end
  endtask

  integer k;
  initial begin
    do_reset;
    // no requests
    for (k=0;k<8;k=k+1) begin tick; if (g0||g1||g2) fail("grant with no request"); end
    // req0 only
    r0=1; wait_gnt(0);
    for (k=0;k<3;k=k+1) begin tick; if(!g0) fail("g0 not held"); end
    r0=0; tick; tick; if (g0) fail("g0 not released");
    do_reset;
    // req1 only (req0 inactive -> move on)
    r1=1; wait_gnt(1);
    for (k=0;k<3;k=k+1) begin tick; if(!g1) fail("g1 not held"); end
    r1=0; tick; tick; if (g1) fail("g1 not released");
    do_reset;
    // req2 only
    r2=1; wait_gnt(2);
    for (k=0;k<3;k=k+1) begin tick; if(!g2) fail("g2 not held"); end
    r2=0; tick; tick; if (g2) fail("g2 not released");
    do_reset;
    // all requesting: master 0 first
    r0=1; r1=1; r2=1; wait_gnt(0);
    for (k=0;k<3;k=k+1) begin tick; if(!g0||g1||g2) fail("g0 not held with all req"); end
    // drop req0: next request state is REQ_1 -> master 1
    r0=0; wait_gnt(1);
    for (k=0;k<3;k=k+1) begin tick; if(!g1||g0||g2) fail("g1 not held"); end
    r1=0; wait_gnt(2);
    r2=0; tick; tick; if (g0||g1||g2) fail("grant remains after all released");
    // no requests again
    for (k=0;k<6;k=k+1) begin tick; if (g0||g1||g2) fail("grant with no request 2"); end
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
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

  task fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", m); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER1 =====
module tb_REQ_GRANT_MASTER1;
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

  task fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] %0s", m); end
  endtask

  task chk_excl;
    if ((g0 + g1 + g2) > 1) fail("multiple grants");
  endtask

  task chk_mux(input [7:0] a, input [7:0] d, input s, input w);
    if (ao !== a) fail("addr_o mismatch");
    if (dout !== d) fail("data_o mismatch");
    if (so !== s) fail("stb_o mismatch");
    if (wo !== w) fail("we_o mismatch");
  endtask

  // advance one cycle, sample just before next drive point
  task tick;
    begin @(negedge clk); #1; chk_excl; end
  endtask

  task set_m1(input [7:0] a, input [7:0] d, input s, input w);
    begin a1 = a; d1 = d; s1 = s; w1 = w; end
  endtask

  integer i, n;
  reg [7:0] pa [0:3];
  reg [7:0] pd [0:3];

  initial begin
    pa[0] = 8'hA5; pd[0] = 8'h3C;
    pa[1] = 8'h5A; pd[1] = 8'hC3;
    pa[2] = 8'hFF; pd[2] = 8'h00;
    pa[3] = 8'h01; pd[3] = 8'h80;
    a0 = 8'h11; d0 = 8'h22; s0 = 1; w0 = 0;
    a2 = 8'h77; d2 = 8'h88; s2 = 1; w2 = 1;
    a1 = 8'hA5; d1 = 8'h3C; s1 = 1; w1 = 1;
    r0 = 0; r1 = 0; r2 = 0;
    rst = 1;
    repeat (3) @(negedge clk);
    rst = 0;
    tick; tick;
    if (g0 || g1 || g2) fail("unexpected grant without request");

    for (n = 0; n < 2; n = n + 1) begin
      // grant acquisition
      set_m1(pa[0], pd[0], 1, 1);
      r1 = 1;
      i = 0;
      while (!g1 && i < 8) begin tick; i = i + 1; end
      if (!g1) fail("gnt1 not asserted with req1");
      if (g0 || g2) fail("other grants with gnt1");
      chk_mux(pa[0], pd[0], 1, 1);

      // mux follows master1 inputs
      for (i = 0; i < 4; i = i + 1) begin
        set_m1(pa[i], pd[i], i[0], i[1]);
        tick;
        if (!g1) fail("gnt1 dropped while req1 high");
        chk_mux(pa[i], pd[i], i[0], i[1]);
      end
      set_m1(8'hC4, 8'h4D, 1, 1);

      // retention under contention
      if (n == 1) begin r0 = 1; r2 = 1; end
      else r2 = 1;
      for (i = 0; i < 6; i = i + 1) begin
        tick;
        if (!g1) fail("gnt1 not retained under contention");
        if (g0 || g2) fail("other grant during master1 hold");
        chk_mux(8'hC4, 8'h4D, 1, 1);
      end

      // release: next should be REQ_2 -> gnt2 even if req0 pending
      r1 = 0;
      tick;
      if (g1) begin
        tick;
        if (g1) fail("gnt1 not released after req1 low");
      end
      if (g0) fail("gnt0 granted right after master1 (expected REQ_2)");
      i = 0;
      while (!g2 && i < 3) begin tick; i = i + 1; end
      if (!g2) fail("gnt2 not granted after release of master1");
      if (g0 || g1) fail("wrong grant with gnt2");
      chk_mux(a2, d2, 1, 1);

      // release everything
      r0 = 0; r2 = 0;
      repeat (4) tick;
      if (g0 || g1 || g2) fail("grants not cleared");
    end

    // plain release without contention
    r1 = 1;
    i = 0;
    while (!g1 && i < 8) begin tick; i = i + 1; end
    if (!g1) fail("gnt1 not reacquired");
    r1 = 0;
    tick;
    if (g1) tick;
    if (g1) fail("gnt1 stuck after release");

    $display("PASS: [REQ_GRANT_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %0s", msg); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, s1, w1, s2, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task check(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g0 !== 1'b1 || g1 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] grant wrong %b%b%b", g0, g1, g2); end
      if (ao !== ea) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o %h exp %h", ao, ea); end
      if (dout !== ed) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o %h exp %h", dout, ed); end
      if (so !== es) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o %b exp %b", so, es); end
      if (wo !== ew) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o %b exp %b", wo, ew); end
    end
  endtask

  task drive(input [7:0] a, input [7:0] d, input s, input w);
    begin
      @(negedge clk);
      a0 = a; d0 = d; s0 = s; w0 = w;
      a1 = ~a; d1 = ~d; s1 = ~s; w1 = ~w;
      a2 = a ^ 8'h5A; d2 = d ^ 8'hA5; s2 = ~s; w2 = ~w;
      #1;
      check(a, d, s, w);
    end
  endtask

  task grant0;
    begin
      @(negedge clk);
      r0 = 1;
      repeat (3) @(negedge clk);
    end
  endtask

  integer i;
  initial begin
    a0 = 0; d0 = 0; a1 = 0; d1 = 0; a2 = 0; d2 = 0;
    s0 = 0; w0 = 0; s1 = 0; w1 = 0; s2 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    grant0;
    for (i = 0; i < 4; i = i + 1)
      drive($urandom, $urandom, i[1], i[0]);
    drive(8'hA5, 8'h3C, 1, 1);
    drive(8'h00, 8'hFF, 1, 0);
    drive(8'hFF, 8'h00, 0, 1);
    for (i = 0; i < 20; i = i + 1)
      drive($urandom, $urandom, $urandom, $urandom);
    // release and re-grant
    @(negedge clk);
    r0 = 0;
    repeat (6) @(negedge clk);
    grant0;
    drive(8'h12, 8'h34, 1, 1);
    drive(8'h56, 8'h78, 1, 0);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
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

  task automatic chk(input string tag);
    if (!g1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not asserted %s", tag); end
    if (ao !== a1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch %s", tag); end
    if (dout !== d1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch %s", tag); end
    if (so !== s1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch %s", tag); end
    if (wo !== w1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch %s", tag); end
  endtask

  task automatic run(input [7:0] ad, input [7:0] da, input st, input we);
    integer i;
    reg got;
    begin
      @(negedge clk);
      a1 = ad; d1 = da; s1 = st; w1 = we;
      a0 = ~ad; d0 = ~da; s0 = ~st; w0 = ~we;
      a2 = ad ^ 8'h5A; d2 = da ^ 8'hA5; s2 = ~st; w2 = ~we;
      r0 = 0; r2 = 0; r1 = 1;
      got = 0;
      for (i = 0; i < 10 && !got; i = i + 1) begin
        @(negedge clk);
        if (g1) got = 1;
      end
      if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] no grant to master 1"); end
      if (g0 || g2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] extra grant"); end
      chk("initial");
      repeat (2) begin
        @(negedge clk);
        chk("held");
      end
      // change master 1 inputs while granted
      a1 = ~ad; d1 = da ^ 8'hFF ^ 8'h0F; s1 = ~st; w1 = ~we;
      #1 chk("changed");
      @(negedge clk);
      chk("changed held");
      r1 = 0;
      repeat (4) @(negedge clk);
    end
  endtask

  integer k;
  initial begin
    rst = 1; r0 = 0; r1 = 0; r2 = 0;
    a0 = 0; a1 = 0; a2 = 0; d0 = 0; d1 = 0; d2 = 0;
    s0 = 0; s1 = 0; s2 = 0; w0 = 0; w1 = 0; w2 = 0;
    repeat (3) @(posedge clk);
    @(negedge clk); rst = 0;
    repeat (2) @(negedge clk);
    run(8'hA1, 8'h3C, 1, 1);
    run(8'h12, 8'h34, 1, 0);
    run(8'h56, 8'h78, 0, 1);
    run(8'hFF, 8'h00, 0, 0);
    run(8'h00, 8'hFF, 1, 1);
    for (k = 0; k < 8; k = k + 1)
      run(8'h11 * k + 8'h07, 8'h23 * k + 8'h91, k[0], k[1]);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, r0, s1, w1, r1, s2, w2, r2;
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

  task check_out(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not asserted"); end
      if (ao !== ea) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o %h exp %h", ao, ea); end
      if (dout !== ed) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o %h exp %h", dout, ed); end
      if (so !== es) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o %b exp %b", so, es); end
      if (wo !== ew) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o %b exp %b", wo, ew); end
    end
  endtask

  task run_case(input [7:0] ea, input [7:0] ed, input es, input ew);
    integer i;
    reg [7:0] t;
    begin
      @(negedge clk);
      r2 = 0;
      repeat (4) @(negedge clk);
      a2 = ea; d2 = ed; s2 = es; w2 = ew;
      a0 = ~ea; d0 = ~ed; s0 = ~es; w0 = ~ew;
      a1 = ea ^ 8'h5A; d1 = ed ^ 8'hA5; s1 = ~es; w1 = ~ew;
      r2 = 1;
      i = 0;
      while (g2 !== 1'b1 && i < 20) begin
        @(negedge clk);
        i = i + 1;
      end
      if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 never asserted"); end
      #1;
      check_out(ea, ed, es, ew);
      if (g0 !== 1'b0 || g1 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] other grants asserted"); end
      // change inputs while granted; outputs must follow master 2
      @(negedge clk);
      t = ~ea; a2 = t; t = ~ed; d2 = t; s2 = ~es; w2 = ~ew;
      #1;
      check_out(~ea, ~ed, ~es, ~ew);
      a2 = ea; d2 = ed; s2 = es; w2 = ew;
      #1;
      check_out(ea, ed, es, ew);
      @(negedge clk);
      #1;
      check_out(ea, ed, es, ew);
    end
  endtask

  initial begin
    rst = 1;
    a0 = 0; d0 = 0; a1 = 0; d1 = 0; a2 = 0; d2 = 0;
    s0 = 0; w0 = 0; r0 = 0; s1 = 0; w1 = 0; r1 = 0; s2 = 0; w2 = 0; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    run_case(8'hA3, 8'h5C, 0, 0);
    run_case(8'h12, 8'h34, 1, 0);
    run_case(8'hC7, 8'h9E, 1, 1);
    run_case(8'h3D, 8'hF0, 0, 1);
    run_case(8'h00, 8'hFF, 1, 1);
    run_case(8'hFF, 8'h00, 1, 0);
    run_case(8'h81, 8'h18, 1, 1);
    r2 = 0;
    repeat (3) @(negedge clk);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_REQUEST_STATE_TRANSITIONS u_REQ_REQUEST_STATE_TRANSITIONS();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER1 u_REQ_GRANT_MASTER1();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_REQUEST_STATE_TRANSITIONS.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER1.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
