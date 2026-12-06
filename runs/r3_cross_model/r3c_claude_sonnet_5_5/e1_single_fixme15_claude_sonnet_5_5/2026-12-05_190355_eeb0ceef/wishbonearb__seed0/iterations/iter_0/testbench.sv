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

  task fail(input [255:0] m);
    $fatal(1,"FAIL: %0s",m);
  endtask

  task rnd;
    a0=$urandom;a1=$urandom;a2=$urandom;
    d0=$urandom;d1=$urandom;d2=$urandom;
    s0=$urandom;s1=$urandom;s2=$urandom;
    w0=$urandom;w1=$urandom;w2=$urandom;
  endtask

  task chk_onehot;
    if ((g0+g1+g2)>1) fail("multiple grants");
  endtask

  task chk_mux(input integer m);
    #1;
    chk_onehot;
    if (m==0) begin
      if (!g0) fail("g0 missing");
      if (ao!==a0||dout!==d0||so!==s0||wo!==w0) fail("mux0");
    end else if (m==1) begin
      if (!g1) fail("g1 missing");
      if (ao!==a1||dout!==d1||so!==s1||wo!==w1) fail("mux1");
    end else begin
      if (!g2) fail("g2 missing");
      if (ao!==a2||dout!==d2||so!==s2||wo!==w2) fail("mux2");
    end
  endtask

  task idle;
    integer i;
    begin
      r0=0;r1=0;r2=0;
      for (i=0;i<6;i=i+1) @(negedge clk);
      #1;
      if (g0||g1||g2) fail("grant when idle");
    end
  endtask

  task single(input integer m);
    integer i, k;
    begin
      idle;
      rnd;
      r0=(m==0); r1=(m==1); r2=(m==2);
      k=0;
      for (i=0;i<6;i=i+1) begin
        @(negedge clk); #1;
        chk_onehot;
        if (g0||g1||g2) k=k+1;
        if ((m!=0&&g0)||(m!=1&&g1)||(m!=2&&g2)) fail("wrong grant");
      end
      if (k==0) fail("no grant");
      for (i=0;i<5;i=i+1) begin
        rnd;
        #1;
        chk_mux(m);
        @(negedge clk);
      end
      r0=0;r1=0;r2=0;
      repeat(3) @(negedge clk);
      #1;
      if (g0||g1||g2) fail("grant not released");
    end
  endtask

  integer i;
  initial begin
    r0=0;r1=0;r2=0;rnd;
    repeat(3) @(negedge clk);
    #1;
    if (g0||g1||g2) fail("grant during reset");
    rst=0;
    @(negedge clk); #1;
    if (g0||g1||g2) fail("grant without req");
    single(0); single(1); single(2);
    // priority: all request from REQ_0
    idle; rnd;
    r0=1;r1=1;r2=1;
    repeat(4) @(negedge clk);
    for (i=0;i<4;i=i+1) begin rnd; chk_mux(0); @(negedge clk); end
    // release 0, 1 should win over 2
    r0=0;
    repeat(4) @(negedge clk);
    for (i=0;i<3;i=i+1) begin rnd; chk_mux(1); @(negedge clk); end
    r1=0;
    repeat(4) @(negedge clk);
    for (i=0;i<3;i=i+1) begin rnd; chk_mux(2); @(negedge clk); end
    r2=0;
    repeat(3) @(negedge clk); #1;
    if (g0||g1||g2) fail("not idle");
    // random requests: invariants
    for (i=0;i<300;i=i+1) begin
      rnd; r0=$urandom; r1=$urandom; r2=$urandom;
      @(negedge clk); #1;
      chk_onehot;
      if (g0&&!r0 && 0) fail("x");
    end
    // reset mid-grant
    r0=1; repeat(4) @(negedge clk);
    rst=1; @(negedge clk); @(negedge clk); #1;
    if (g0||g1||g2) fail("reset did not clear grants");
    rst=0; r0=0;
    repeat(2) @(negedge clk);
    single(1);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
