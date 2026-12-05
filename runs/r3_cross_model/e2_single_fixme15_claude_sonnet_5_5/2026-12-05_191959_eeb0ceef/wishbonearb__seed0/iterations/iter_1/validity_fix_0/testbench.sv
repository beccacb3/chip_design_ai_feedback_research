`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1;
  reg [7:0] a0,a1,a2,d0,d1,d2;
  reg s0,s1,s2,w0,w1,w2,r0,r1,r2;
  wire g0,g1,g2,so,wo;
  wire [7:0] ao,dout;
  wishboneArb dut(.clk(clk),.rst(rst),.addr0_i(a0),.data0_i(d0),.stb0_i(s0),.we0_i(w0),.req0(r0),.gnt0(g0),
    .addr1_i(a1),.data1_i(d1),.stb1_i(s1),.we1_i(w1),.req1(r1),.gnt1(g1),
    .addr2_i(a2),.data2_i(d2),.stb2_i(s2),.we2_i(w2),.req2(r2),.gnt2(g2),
    .addr_o(ao),.data_o(dout),.stb_o(so),.we_o(wo));
  always #5 clk=~clk;

  // one-hot invariant, sampled mid-phase (away from stimulus edge)
  reg [1:0] cnt;
  always @(posedge clk) begin
    #4;
    cnt = {1'b0,g0} + {1'b0,g1} + {1'b0,g2};
    if (!rst && cnt > 2'd1) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not one-hot");
  end

  task tick(input integer n); begin repeat(n) @(negedge clk); end endtask

  function [2:0] gv; input dummy; begin gv = {g2,g1,g0}; end endfunction

  task chk_mux(input integer m);
    begin
      if (m==0 && !(ao===a0 && dout===d0 && so===s0 && wo===w0))
        $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER0] mux mismatch");
      if (m==1 && !(ao===a1 && dout===d1 && so===s1 && wo===w1))
        $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER1] mux mismatch");
      if (m==2 && !(ao===a2 && dout===d2 && so===s2 && wo===w2))
        $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER2] mux mismatch");
    end
  endtask

  // wait up to max cycles for grant of master m
  task wait_grant(input integer m, input integer max);
    integer i; reg got;
    begin
      got=0;
      for (i=0;i<max && !got;i=i+1) begin tick(1); if (gv(0)[m]) got=1; end
      if (!got) begin
        if (m==0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] master0 not granted");
        if (m==1) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] master1 not granted");
        $fatal(1,"FAIL: [REQ_GRANT_MASTER2] master2 not granted");
      end
      if (gv(0) != (3'b001<<m)) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not exclusive for master %0d", m);
    end
  endtask

  task fail_grp(input integer m, input integer kind);
    begin
      if (m==0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] grant check %0d", kind);
      if (m==1) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] grant check %0d", kind);
      $fatal(1,"FAIL: [REQ_GRANT_MASTER2] grant check %0d", kind);
    end
  endtask

  task hold_chk(input integer m, input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) begin
        tick(1);
        if (gv(0) != (3'b001<<m)) fail_grp(m,1);
        chk_mux(m);
      end
    end
  endtask

  task all_off; begin r0=0;r1=0;r2=0; end endtask

  task idle;
    begin
      all_off; tick(5);
      if (gv(0)!=0) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant without request");
    end
  endtask

  task single(input integer m);
    begin
      all_off; tick(2);
      r0=(m==0); r1=(m==1); r2=(m==2);
      wait_grant(m,8);
      chk_mux(m);
      hold_chk(m,4);
      all_off; tick(3);
      if (gv(0)!=0) fail_grp(m,2);
    end
  endtask

  task reset_with_req(input integer m);
    begin
      rst=1; r0=(m==0); r1=(m==1); r2=(m==2);
      tick(3);
      if (gv(0)!=0) $fatal(1,"FAIL: [REQ_RESET] grants during reset, req master %0d", m);
      if (!(ao===a0 && dout===d0 && so===s0 && wo===w0))
        $fatal(1,"FAIL: [REQ_RESET] mux not on master0 during reset");
      all_off; tick(1); rst=0;
    end
  endtask

  integer k;
  initial begin
    a0=8'h11;a1=8'h22;a2=8'h33;d0=8'hA1;d1=8'hB2;d2=8'hC3;
    s0=1;s1=1;s2=1;w0=1;w1=0;w2=1;r0=0;r1=0;r2=0;
    rst=1; tick(3);
    // reset with each master requesting
    for (k=0;k<3;k=k+1) reset_with_req(k);
    rst=1; r0=1;r1=1;r2=1; tick(3);
    if (gv(0)!=0) $fatal(1,"FAIL: [REQ_RESET] grants during reset, all req");
    all_off; tick(1); rst=0;
    idle;
    // no master requesting for a while
    tick(6);
    if (gv(0)!=0) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant with no request");

    for (k=0;k<3;k=k+1) single(k);
    // vary data/strobe/we per master
    a0=8'h5A;d0=8'h3C;s0=0;w0=0; single(0);
    a1=8'h77;d1=8'h88;s1=0;w1=1; single(1);
    a2=8'h99;d2=8'h66;s2=0;w2=0; single(2);
    a0=8'hF0;d0=8'h0F;s0=1;w0=1; single(0);
    a1=8'hE1;d1=8'h1E;s1=1;w1=0; single(1);
    a2=8'hD2;d2=8'h2D;s2=1;w2=1; single(2);
    // repeated single access in different order
    single(2); single(1); single(0);

    // contention: reset puts FSM in REQ_0, all requests rise at once
    rst=1; all_off; tick(2);
    r0=1;r1=1;r2=1; tick(1); rst=0;
    wait_grant(0,4);
    chk_mux(0);
    hold_chk(0,8);          // retained under contention
    r0=0;
    tick(1);
    if (g0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] grant not released");
    wait_grant(1,4);        // next in cyclic order
    chk_mux(1);
    hold_chk(1,6);
    r1=0;
    tick(1);
    if (g1) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] grant not released");
    wait_grant(2,4);
    chk_mux(2);
    hold_chk(2,6);
    r2=0; tick(4);
    if (gv(0)!=0) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] release failed");

    // round-robin wrap: master 2 release then master 0 requests
    r2=1; wait_grant(2,8); r0=1; hold_chk(2,3); r2=0; tick(1);
    if (g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] grant not released");
    wait_grant(0,4); chk_mux(0);
    r0=0; tick(4);
    if (gv(0)!=0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] release failed");

    // reset while granted
    all_off; tick(2);
    r1=1; wait_grant(1,8); hold_chk(1,2);
    rst=1; tick(2);
    if (gv(0)!=0) $fatal(1,"FAIL: [REQ_RESET] grant not cleared by reset");
    all_off; tick(1); rst=0; tick(3);
    idle;
    single(1);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
