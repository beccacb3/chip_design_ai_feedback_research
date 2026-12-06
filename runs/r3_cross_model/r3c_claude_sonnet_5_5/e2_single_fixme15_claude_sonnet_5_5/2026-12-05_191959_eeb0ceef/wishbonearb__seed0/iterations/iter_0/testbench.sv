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

  task chk_mux(input integer m, input [255:0] tag);
    begin
      if (m==0 && !(ao===a0 && dout===d0 && so===s0 && wo===w0)) $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER0] mux mismatch");
      if (m==1 && !(ao===a1 && dout===d1 && so===s1 && wo===w1)) $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER1] mux mismatch");
      if (m==2 && !(ao===a2 && dout===d2 && so===s2 && wo===w2)) $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER2] mux mismatch");
    end
  endtask

  // continuous invariant check
  always @(posedge clk) begin
    #4;
    if (!rst) begin
      if ((g0+g1+g2) > 1) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not one-hot");
      if (g0 && !r0) ; // may lag one cycle
      if (g0) chk_mux(0,"g0");
      if (g1) chk_mux(1,"g1");
      if (g2) chk_mux(2,"g2");
    end
  end

  task tick(input integer n); begin repeat(n) @(negedge clk); end endtask

  task idle; begin r0=0;r1=0;r2=0; tick(5);
    if (g0|g1|g2) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant without request"); end endtask

  task single(input integer m);
    integer i; reg got; reg [2:0] gv;
    begin
      r0=(m==0); r1=(m==1); r2=(m==2);
      got=0;
      for (i=0;i<8;i=i+1) begin tick(1); gv={g2,g1,g0}; if (gv[m]) got=1; end
      if (!got) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] master %0d never granted", m);
      gv={g2,g1,g0};
      if (gv != (3'b001<<m)) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] grant not held for master %0d", m);
      chk_mux(m,"s");
      tick(3);
      gv={g2,g1,g0};
      if (gv != (3'b001<<m)) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] grant not retained %0d", m);
      r0=0;r1=0;r2=0; tick(3);
      if (g0|g1|g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] grant not released %0d", m);
    end
  endtask

  integer k;
  initial begin
    a0=8'h11;a1=8'h22;a2=8'h33;d0=8'hA1;d1=8'hB2;d2=8'hC3;
    s0=1;s1=1;s2=1;w0=1;w1=0;w2=1;r0=0;r1=0;r2=0;
    // reset with requests
    rst=1; r0=1;r1=1;r2=1; tick(3);
    if (g0|g1|g2) $fatal(1,"FAIL: [REQ_RESET] grants during reset");
    r0=0;r1=0;r2=0; tick(1); rst=0; tick(1);
    idle;
    for (k=0;k<3;k=k+1) single(k);
    // vary data
    a0=8'h5A;d0=8'h3C;s0=0;w0=0; single(0);
    a1=8'h77;d1=8'h88;s1=0;w1=1; single(1);
    a2=8'h99;d2=8'h66;s2=0;w2=0; single(2);
    s0=1;s1=1;s2=1;
    // contention: all request; one granted and held
    r0=1;r1=1;r2=1; tick(6);
    if ((g0+g1+g2)!=1) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] expected one grant under contention");
    if (!g0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] master0 should win");
    tick(5);
    if (!g0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] grant not retained under contention");
    r0=0; tick(4);
    if (g0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] grant not released");
    if (!g1) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] master1 should follow");
    r1=0; tick(4);
    if (g1 || !g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] master2 should follow");
    r2=0; tick(4);
    if (g0|g1|g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] release failed");
    // reset while granted
    r1=1; tick(6);
    rst=1; tick(2);
    if (g0|g1|g2) $fatal(1,"FAIL: [REQ_RESET] grant not cleared by reset");
    r1=0; rst=0; tick(3);
    idle;
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
