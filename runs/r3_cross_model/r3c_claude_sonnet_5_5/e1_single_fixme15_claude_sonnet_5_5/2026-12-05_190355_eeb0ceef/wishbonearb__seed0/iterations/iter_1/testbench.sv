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

  reg [2:0] gv;
  integer i, j;

  task fail(input [255:0] m);
    $fatal(1,"FAIL: %0s",m);
  endtask

  task rnd;
    a0=$urandom;a1=$urandom;a2=$urandom;
    d0=$urandom;d1=$urandom;d2=$urandom;
    s0=$urandom;s1=$urandom;s2=$urandom;
    w0=$urandom;w1=$urandom;w2=$urandom;
  endtask

  task getg;
    gv = {g2,g1,g0};
    if (^gv === 1'bx) fail("grant X/Z");
    if (gv!=3'b000 && gv!=3'b001 && gv!=3'b010 && gv!=3'b100) fail("multiple grants");
  endtask

  // check mux for master m (grant must be asserted)
  task chk_mux(input integer m);
    begin
      #1;
      getg;
      if (gv != (3'b001 << m)) fail("expected grant missing/wrong");
      if (m==0) begin
        if (ao!==a0||dout!==d0||so!==s0||wo!==w0) fail("mux0 mismatch");
      end else if (m==1) begin
        if (ao!==a1||dout!==d1||so!==s1||wo!==w1) fail("mux1 mismatch");
      end else begin
        if (ao!==a2||dout!==d2||so!==s2||wo!==w2) fail("mux2 mismatch");
      end
    end
  endtask

  // reset, then release; leaves time at negedge with rst=0, reqs as given
  task do_reset(input [2:0] rq);
    begin
      @(negedge clk);
      r0=0;r1=0;r2=0; rst=1; rnd;
      repeat(3) @(negedge clk);
      #1; getg;
      if (gv!=0) fail("grant during reset");
      @(negedge clk);
      rst=0; r0=rq[0]; r1=rq[1]; r2=rq[2];
    end
  endtask

  // wait (at negedge boundaries) until pred grant; ex: any nonzero grant
  task wait_any;
    integer t;
    begin
      t=0; #1; getg;
      while (gv==0 && t<10) begin @(negedge clk); #1; getg; t=t+1; end
      if (gv==0) fail("no grant within timeout");
    end
  endtask

  // hold current grant n cycles with random data, check mux and stability
  task hold(input integer m, input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin
        rnd; chk_mux(m);
        @(negedge clk);
      end
      #1; getg;
      if (gv != (3'b001<<m)) fail("grant not held while req asserted");
    end
  endtask

  task wait_clear;
    integer t;
    begin
      t=0; #1; getg;
      while (gv!=0 && t<6) begin @(negedge clk); #1; getg; t=t+1; end
      if (gv!=0) fail("grant not released");
    end
  endtask

  // single requester after reset
  task single(input integer m);
    begin
      do_reset(3'b001 << m);
      wait_any;
      if (gv != (3'b001<<m)) fail("wrong master granted");
      hold(m,6);
      r0=0;r1=0;r2=0;
      @(negedge clk);
      wait_clear;
      repeat(4) begin @(negedge clk); #1; getg; if (gv!=0) fail("grant without req"); end
    end
  endtask

  reg [2:0] pg;
  reg [2:0] rq_applied;
  reg [2:0] cnt_low0, cnt_low1, cnt_low2;
  integer lo [0:2];
  integer first;

  initial begin
    r0=0;r1=0;r2=0;rnd;
    // reset checks
    do_reset(3'b000);
    repeat(4) begin @(negedge clk); #1; getg; if (gv!=0) fail("grant without req"); end

    single(0); single(1); single(2);

    // priority from REQ_0: all request, master 0 wins
    do_reset(3'b111);
    wait_any;
    if (gv!=3'b001) fail("master 0 must win after reset with all requests");
    hold(0,8);
    // release 0: next is 1 or 2, never 0
    r0=0;
    @(negedge clk);
    #1; getg;
    j=0;
    while ((gv==3'b001 || gv==0) && j<10) begin @(negedge clk); #1; getg; j=j+1; end
    if (gv==3'b001 || gv==0) fail("no handover after release of master 0");
    first = (gv==3'b010) ? 1 : 2;
    hold(first,5);
    // release it; other master gets bus
    if (first==1) r1=0; else r2=0;
    @(negedge clk);
    j=0; #1; getg;
    while ((gv==(3'b001<<first) || gv==0) && j<10) begin @(negedge clk); #1; getg; j=j+1; end
    if (gv != (first==1 ? 3'b100 : 3'b010)) fail("remaining master not granted");
    hold((first==1)?2:1,4);
    r0=0;r1=0;r2=0;
    @(negedge clk);
    wait_clear;

    // masters 1 and 2 request from REQ_0: 1 wins
    do_reset(3'b110);
    wait_any;
    if (gv!=3'b010) fail("master 1 must beat master 2");
    hold(1,5);
    r1=0;
    @(negedge clk);
    j=0; #1; getg;
    while (gv!=3'b100 && j<10) begin @(negedge clk); #1; getg; j=j+1; end
    if (gv!=3'b100) fail("master 2 not granted after master 1 released");
    hold(2,4);
    r2=0; @(negedge clk); wait_clear;

    // masters 0 and 2 request: 0 wins
    do_reset(3'b101);
    wait_any;
    if (gv!=3'b001) fail("master 0 must beat master 2");
    hold(0,4);
    r0=0; @(negedge clk);
    j=0; #1; getg;
    while (gv!=3'b100 && j<10) begin @(negedge clk); #1; getg; j=j+1; end
    if (gv!=3'b100) fail("master 2 not granted after master 0 released");
    r2=0; @(negedge clk); wait_clear;

    // request toggling: grant drops after release and re-grant works
    for (i=0;i<3;i=i+1) begin
      r0=1; @(negedge clk); wait_any; if (gv!=3'b001) fail("re-grant 0");
      hold(0,3);
      r0=0; @(negedge clk); wait_clear;
    end

    // random phase: invariants
    do_reset(3'b000);
    pg=0; rq_applied=0; lo[0]=0; lo[1]=0; lo[2]=0;
    for (i=0;i<600;i=i+1) begin
      @(negedge clk);
      #1; getg;
      // hold: grant at previous sample with req applied high must persist
      if ((pg & rq_applied)!=0 && gv!=pg) fail("grant dropped while req high");
      // grant needs a recent request
      if (g0 && lo[0]>=2) fail("g0 without req");
      if (g1 && lo[1]>=2) fail("g1 without req");
      if (g2 && lo[2]>=2) fail("g2 without req");
      // mux check when grant stable across two samples
      if (gv!=0 && gv==pg) begin
        if (g0 && (ao!==a0||dout!==d0||so!==s0||wo!==w0)) fail("rand mux0");
        if (g1 && (ao!==a1||dout!==d1||so!==s1||wo!==w1)) fail("rand mux1");
        if (g2 && (ao!==a2||dout!==d2||so!==s2||wo!==w2)) fail("rand mux2");
      end
      pg = gv;
      rnd;
      // bias toward holding requests for several cycles
      if (($urandom%3)==0) begin r0=$urandom; r1=$urandom; r2=$urandom; end
      rq_applied = {r2,r1,r0};
      lo[0] = r0 ? 0 : lo[0]+1;
      lo[1] = r1 ? 0 : lo[1]+1;
      lo[2] = r2 ? 0 : lo[2]+1;
    end

    // reset mid-grant
    r0=0;r1=0;r2=0; repeat(3) @(negedge clk);
    r1=1; @(negedge clk); wait_any;
    rst=1; @(negedge clk); @(negedge clk); #1; getg;
    if (gv!=0) fail("reset did not clear grants");
    r1=0;
    @(negedge clk); rst=0;
    repeat(3) begin @(negedge clk); #1; getg; if (gv!=0) fail("grant after reset without req"); end
    single(1);

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
