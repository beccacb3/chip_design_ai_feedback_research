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

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task chk_reset(input [2:0] rq);
    begin
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] grants not deasserted in reset, req=%b", rq); end
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mux not selecting master 0, req=%b", rq); end
    end
  endtask

  task do_reset(input [2:0] rq);
    integer i;
    begin
      @(negedge clk);
      rst = 1; {r2, r1, r0} = rq;
      for (i = 0; i < 3; i = i + 1) begin
        @(negedge clk);
        chk_reset(rq);
      end
    end
  endtask

  task check_priority_after_release;
    integer i;
    reg seen;
    begin
      @(negedge clk);
      rst = 0; r0 = 1; r1 = 1; r2 = 1;
      seen = 0;
      for (i = 0; i < 4; i = i + 1) begin
        @(negedge clk);
        if (g1 === 1'b1 || g2 === 1'b1)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] lower priority granted first after reset"); end
        if (g0 === 1'b1) seen = 1;
      end
      if (!seen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt0 not granted after reset (REQ_0 state)"); end
    end
  endtask

  task get_grant1;
    integer i;
    reg seen;
    begin
      @(negedge clk);
      rst = 0; r0 = 0; r1 = 1; r2 = 0;
      seen = 0;
      for (i = 0; i < 6; i = i + 1) begin
        @(negedge clk);
        if (g1 === 1'b1) seen = 1;
      end
      if (!seen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] setup: gnt1 never granted"); end
    end
  endtask

  integer k;
  initial begin
    rst = 1; r0 = 0; r1 = 0; r2 = 0;
    a0 = 8'hA0; a1 = 8'hA1; a2 = 8'hA2;
    d0 = 8'hD0; d1 = 8'hD1; d2 = 8'hD2;
    s0 = 1; s1 = 0; s2 = 1; w0 = 1; w1 = 1; w2 = 0;

    // reset_active and with each master requesting
    for (k = 0; k < 8; k = k + 1) begin
      do_reset(k[2:0]);
      check_priority_after_release;
    end

    // reset while a master is granted
    get_grant1;
    do_reset(3'b010);
    @(negedge clk);
    chk_reset(3'b010);

    // with different master0 inputs, mux still follows master 0
    a0 = 8'h55; d0 = 8'hAA; s0 = 0; w0 = 0;
    do_reset(3'b100);
    @(negedge clk);
    chk_reset(3'b100);

    // reset from master 2 grant
    @(negedge clk);
    rst = 0; r0 = 0; r1 = 0; r2 = 1;
    repeat (6) @(negedge clk);
    if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] setup: gnt2 never granted"); end
    do_reset(3'b100);

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
    reg __req_done = 1'b0;
  reg clk=0, rst=1;
  reg [7:0] a0=8'h11,d0=8'h22,a1=8'h33,d1=8'h44,a2=8'h55,d2=8'h66;
  reg s0=1,w0=1,s1=0,w1=0,s2=1,w2=0;
  reg r0=0,r1=0,r2=0;
  wire g0,g1,g2,so,wo;
  wire [7:0] ao,dout;

  wishboneArb dut(.clk(clk),.rst(rst),
    .addr0_i(a0),.data0_i(d0),.stb0_i(s0),.we0_i(w0),.req0(r0),.gnt0(g0),
    .addr1_i(a1),.data1_i(d1),.stb1_i(s1),.we1_i(w1),.req1(r1),.gnt1(g1),
    .addr2_i(a2),.data2_i(d2),.stb2_i(s2),.we2_i(w2),.req2(r2),.gnt2(g2),
    .addr_o(ao),.data_o(dout),.stb_o(so),.we_o(wo));

  always #5 clk=~clk;

  task fail(input [511:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", m); end
  endtask

  task cyc(input integer n);
    integer i;
    begin for(i=0;i<n;i=i+1) @(negedge clk); end
  endtask

  task chk_excl;
    begin
      if((g0+g1+g2)>1) fail("more than one grant asserted");
    end
  endtask

  task chk_mux0;
    begin
      #1;
      if(ao!==a0) fail("addr_o mismatch");
      if(dout!==d0) fail("data_o mismatch");
      if(so!==s0) fail("stb_o mismatch");
      if(wo!==w0) fail("we_o mismatch");
    end
  endtask

  task do_reset;
    begin
      @(negedge clk); r0=0;r1=0;r2=0; rst=1;
      cyc(4); rst=0; cyc(1);
    end
  endtask

  // wait for g0==1 within bounded cycles
  task wait_g0;
    integer i;
    reg ok;
    begin
      ok=0;
      for(i=0;i<10 && !ok;i=i+1) begin
        #1;
        if(g0===1'b1) ok=1; else cyc(1);
      end
      if(!ok) fail("gnt0 not asserted");
    end
  endtask

  // after req0 drop: gnt0 must drop within 3 cycles
  task wait_g0_low;
    integer i;
    reg ok;
    begin
      ok=0;
      for(i=0;i<4 && !ok;i=i+1) begin
        #1;
        if(g0===1'b0) ok=1; else cyc(1);
      end
      if(!ok) fail("gnt0 not released");
    end
  endtask

  integer k;
  reg got1;

  initial begin
    @(negedge clk);
    do_reset;
    #1;
    if(g0!==0||g1!==0||g2!==0) fail("grants not idle");

    // Grant acquisition
    r0=1;
    wait_g0;
    if(g1!==0||g2!==0) fail("other grants asserted");
    chk_mux0;

    // Retention under contention, input tracking
    r1=1; r2=1;
    a0=8'hA5; d0=8'h5A; s0=0; w0=0; cyc(1); chk_mux0;
    for(k=0;k<8;k=k+1) begin
      cyc(1);
      #1;
      if(g0!==1) fail("gnt0 lost under contention");
      if(g1!==0||g2!==0) fail("other grant under contention");
      chk_mux0;
      a0=a0+8'h13; d0=d0^8'hF0; s0=~s0; w0=~w0;
      #1; chk_mux0;
    end
    cyc(2); #1;
    if(g0!==1) fail("gnt0 not held");

    // Release: next is REQ_1, master 1 wins over 2
    r0=0;
    wait_g0_low;
    got1=0;
    for(k=0;k<6 && !got1;k=k+1) begin
      #1;
      chk_excl;
      if(g2===1'b1) fail("gnt2 granted before gnt1 after release");
      if(g1===1'b1) got1=1; else cyc(1);
    end
    if(!got1) fail("gnt1 not granted after release");
    #1;
    if(ao!==a1||dout!==d1) fail("mux not master1");

    // Release without contention
    do_reset;
    r0=1;
    wait_g0;
    chk_mux0;
    cyc(3); #1;
    if(g0!==1) fail("gnt0 dropped alone");
    r0=0;
    wait_g0_low;
    cyc(4); #1;
    if(g0!==0||g1!==0||g2!==0) fail("grants not idle after release");

    // Re-acquire, short pulse
    r0=1;
    wait_g0;
    chk_mux0;
    r0=0;
    wait_g0_low;
    cyc(3); #1;
    if(g0!==0) fail("gnt0 stuck");

    $display("PASS: [REQ_GRANT_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER1 =====
module tb_REQ_GRANT_MASTER1;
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
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] %0s", msg); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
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

  // one-hot check every cycle
  always @(posedge clk) begin
    #1;
    if (!rst && ((g0 + g1 + g2) > 1))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] more than one grant asserted"); end
  end

  task fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %0s", m); end
  endtask

  task chk_mux2;
    begin
      if (ao !== a2) fail("addr_o not master2");
      if (dout !== d2) fail("data_o not master2");
      if (so !== s2) fail("stb_o not master2");
      if (wo !== w2) fail("we_o not master2");
    end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; r0 = 0; r1 = 0; r2 = 0;
      repeat (3) @(negedge clk);
      rst = 0;
      @(negedge clk);
      if (g0 || g1 || g2) fail("grant after reset");
    end
  endtask

  task get_grant2;
    integer i;
    begin
      @(negedge clk);
      r2 = 1;
      i = 0;
      while (g2 !== 1'b1 && i < 12) begin
        @(negedge clk);
        i = i + 1;
      end
      if (g2 !== 1'b1) fail("gnt2 not acquired");
      if (g0 || g1) fail("other grant with gnt2");
    end
  endtask

  task release2_expect(input exp0);
    integer i;
    begin
      @(negedge clk);
      r2 = 0;
      i = 0;
      @(negedge clk);
      while (g2 !== 1'b0 && i < 4) begin
        @(negedge clk);
        i = i + 1;
      end
      if (g2 !== 1'b0) fail("gnt2 not released");
      if (exp0) begin
        i = 0;
        while (g0 !== 1'b1 && i < 4) begin
          @(negedge clk);
          i = i + 1;
        end
        if (g0 !== 1'b1) fail("did not go to REQ_0 / gnt0 after release");
        if (g1) fail("gnt1 granted before gnt0");
      end
    end
  endtask

  integer k, t;
  initial begin
    a0 = 8'h11; d0 = 8'h12; s0 = 0; w0 = 0; r0 = 0;
    a1 = 8'h21; d1 = 8'h22; s1 = 0; w1 = 1; r1 = 0;
    a2 = 8'h31; d2 = 8'h32; s2 = 1; w2 = 1; r2 = 0;
    repeat (2) @(negedge clk);
    do_reset;

    // grant with request, no contention
    get_grant2;
    chk_mux2;
    // retention, changing master2 inputs
    for (k = 0; k < 8; k = k + 1) begin
      a2 = 8'h40 + k; d2 = 8'hA0 + k; s2 = k[0]; w2 = ~k[0];
      @(negedge clk);
      if (g2 !== 1'b1) fail("gnt2 dropped while req2 held");
      chk_mux2;
    end
    release2_expect(0);
    repeat (2) @(negedge clk);

    // contention: hold req2 while req0/req1 asserted
    do_reset;
    get_grant2;
    r0 = 1; r1 = 1;
    for (k = 0; k < 10; k = k + 1) begin
      a0 = $random; d0 = $random; a1 = $random; d1 = $random;
      s0 = $random; s1 = $random; w0 = $random; w1 = $random;
      @(negedge clk);
      if (g2 !== 1'b1) fail("gnt2 lost under contention");
      if (g0 || g1) fail("other grant under contention");
      chk_mux2;
    end
    // release: must go to REQ_0, gnt0 wins over gnt1
    release2_expect(1);
    if (g2) fail("gnt2 reasserted");

    // repeat acquisitions
    for (t = 0; t < 3; t = t + 1) begin
      do_reset;
      a2 = $random; d2 = $random; s2 = 1; w2 = t[0];
      get_grant2;
      chk_mux2;
      repeat (3) @(negedge clk);
      if (g2 !== 1'b1) fail("gnt2 not held");
      release2_expect(0);
    end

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

  task check(input [7:0] a, input [7:0] d, input s, input w);
    begin
      #1;
      if (ao !== a) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o %h expected %h", ao, a); end
      if (dout !== d) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o %h expected %h", dout, d); end
      if (so !== s) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch"); end
      if (wo !== w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch"); end
    end
  endtask

  task scen(input [7:0] a, input [7:0] d, input s, input w);
    integer i;
    begin
      @(negedge clk);
      a0 = a; d0 = d; s0 = s; w0 = w;
      a1 = ~a; d1 = ~d; s1 = ~s; w1 = ~w;
      a2 = a ^ 8'h5A; d2 = d ^ 8'hA5; s2 = ~s; w2 = ~w;
      r0 = 1; r1 = 0; r2 = 0;
      i = 0;
      while (g0 !== 1'b1 && i < 10) begin @(negedge clk); i = i + 1; end
      if (g0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 not asserted"); end
      check(a, d, s, w);
      // live change of master 0 inputs while granted
      a0 = ~a; d0 = ~d; s0 = ~s; w0 = ~w;
      check(~a, ~d, ~s, ~w);
      a0 = a; d0 = d; s0 = s; w0 = w;
      check(a, d, s, w);
      // release
      @(negedge clk);
      r0 = 0;
      repeat (4) @(negedge clk);
    end
  endtask

  initial begin
    a0 = 0; d0 = 0; a1 = 0; d1 = 0; a2 = 0; d2 = 0;
    s0 = 0; w0 = 0; s1 = 0; w1 = 0; s2 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // mux_selects_master0
    scen(8'h12, 8'h34, 0, 0);
    scen(8'hFF, 8'h00, 0, 0);
    // with strobe
    scen(8'hA3, 8'h5C, 1, 0);
    // write
    scen(8'h3C, 8'hC3, 1, 1);
    // distinct data
    scen(8'h01, 8'h80, 0, 1);
    scen(8'h80, 8'h01, 1, 1);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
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

  task chk(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not asserted"); end
      if (g0 !== 1'b0 || g2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] other grants asserted"); end
      if (ao !== ea) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o %h exp %h", ao, ea); end
      if (dout !== ed) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o %h exp %h", dout, ed); end
      if (so !== es) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch"); end
      if (wo !== ew) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch"); end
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
      if (g1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 never asserted"); end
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
      if (g1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not released"); end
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
  integer i, k;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task check_out;
    begin
      if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not asserted"); end
      if (g0 !== 1'b0 || g1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] other grants asserted"); end
      if (ao !== a2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o mismatch %h vs %h", ao, a2); end
      if (dout !== d2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o mismatch %h vs %h", dout, d2); end
      if (so !== s2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o mismatch"); end
      if (wo !== w2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o mismatch"); end
    end
  endtask

  task drive(input [7:0] A2, input [7:0] D2, input S2, input W2);
    begin
      a2 = A2; d2 = D2; s2 = S2; w2 = W2;
      a0 = ~A2; d0 = ~D2; s0 = ~S2; w0 = ~W2;
      a1 = A2 ^ 8'h5A; d1 = D2 ^ 8'hA5; s1 = ~S2; w1 = ~W2;
    end
  endtask

  task release_req;
    begin
      @(negedge clk);
      r2 = 0;
      k = 0;
      while (g2 !== 1'b0 && k < 10) begin @(negedge clk); k = k + 1; end
      if (g2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not released"); end
      repeat (4) @(negedge clk);
    end
  endtask

  task get_grant;
    begin
      @(negedge clk);
      r2 = 1;
      k = 0;
      while (g2 !== 1'b1 && k < 20) begin @(negedge clk); k = k + 1; end
      if (g2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 never asserted"); end
    end
  endtask

  initial begin
    r0 = 0; r1 = 0; r2 = 0;
    drive(8'h00, 8'h00, 0, 0);
    rst = 1;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    for (i = 0; i < 4; i = i + 1) begin
      drive(8'hC3 + i, 8'h3C + i * 7, i[0], i[1]);
      get_grant;
      check_out;
      // change inputs while granted
      drive(8'h11 * (i + 1), 8'hE7 - i, ~i[0], ~i[1]);
      #1; check_out;
      drive(8'hA0 + i, 8'h0F + i, i[1], i[0]);
      #1; check_out;
      release_req;
    end

    for (i = 0; i < 20; i = i + 1) begin
      drive($random, $random, $random, $random);
      get_grant;
      check_out;
      drive($random, $random, $random, $random);
      #1; check_out;
      release_req;
    end

    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER1 u_REQ_GRANT_MASTER1();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER1.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
