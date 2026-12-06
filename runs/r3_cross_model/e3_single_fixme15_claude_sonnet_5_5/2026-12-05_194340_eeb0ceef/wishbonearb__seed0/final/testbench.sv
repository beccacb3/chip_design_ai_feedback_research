module tb;
  reg clk=0, rst=1;
  reg [7:0] a0,a1,a2,d0,d1,d2;
  reg s0,s1,s2,w0,w1,w2,r0,r1,r2;
  wire g0,g1,g2,so,wo;
  wire [7:0] ao,do_;
  wishboneArb dut(.clk(clk),.rst(rst),.addr0_i(a0),.data0_i(d0),.stb0_i(s0),.we0_i(w0),.req0(r0),.gnt0(g0),
    .addr1_i(a1),.data1_i(d1),.stb1_i(s1),.we1_i(w1),.req1(r1),.gnt1(g1),
    .addr2_i(a2),.data2_i(d2),.stb2_i(s2),.we2_i(w2),.req2(r2),.gnt2(g2),
    .addr_o(ao),.data_o(do_),.stb_o(so),.we_o(wo));
  always #5 clk=~clk;

  // per-cycle checks at negedge
  always @(negedge clk) begin
    if ((g0+g1+g2) > 1) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] multiple grants");
    if (g0 && !(ao===a0 && do_===d0 && so===s0 && wo===w0))
      $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER0] mux mismatch");
    if (g1 && !(ao===a1 && do_===d1 && so===s1 && wo===w1))
      $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER1] mux mismatch");
    if (g2 && !(ao===a2 && do_===d2 && so===s2 && wo===w2))
      $fatal(1,"FAIL: [REQ_OUTPUT_MUX_MASTER2] mux mismatch");
  end

  task cyc(input integer n); integer i; begin
    for (i=0;i<n;i=i+1) @(negedge clk); end endtask

  task doreset; begin
    rst=1; cyc(2);
    if (g0||g1||g2) $fatal(1,"FAIL: [REQ_RESET] grant during reset");
    rst=0; end endtask

  function gv(input integer m); begin
    gv = (m==0)?g0:(m==1)?g1:g2; end endfunction

  task setreq(input integer m, input v); begin
    if (m==0) r0=v; else if (m==1) r1=v; else r2=v; end endtask

  task single(input integer m);
    integer i; reg ok; begin
    doreset;
    setreq(m,1);
    ok=0;
    for (i=0;i<6;i=i+1) begin cyc(1); if (gv(m)) ok=1; end
    if (!ok) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not acquired m=%0d",m);
    // retention under contention
    r0=1; r1=1; r2=1;
    for (i=0;i<6;i=i+1) begin
      cyc(1);
      if (!gv(m) && m==0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] grant lost");
    end
    r0=0; r1=0; r2=0;
    setreq(m,1);
    cyc(1);
    if (!gv(m)) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] retention m=%0d",m);
    setreq(m,0);
    cyc(3);
    if (g0||g1||g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] grant not released m=%0d",m);
  end endtask

  integer k, i2; reg any;
  initial begin
    a0=8'h11;a1=8'h22;a2=8'h33;d0=8'hA1;d1=8'hB2;d2=8'hC3;
    s0=1;s1=0;s2=1;w0=1;w1=0;w2=1;r0=0;r1=0;r2=0;
    cyc(2);
    doreset;
    for (k=0;k<3;k=k+1) single(k);
    // vary strobe/we
    s0=0;s1=1;s2=0;w0=0;w1=1;w2=0;a0=8'h5A;d1=8'h3C;
    for (k=0;k<3;k=k+1) single(k);
    // reset with requests
    r0=1;r1=1;r2=1; cyc(4);
    rst=1; cyc(2);
    if (g0||g1||g2) $fatal(1,"FAIL: [REQ_RESET] grant with reqs in reset");
    rst=0; r0=0;r1=0;r2=0;
    // no requests
    cyc(6);
    if (g0||g1||g2) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant without request");
    // all requesting: someone granted, then release each in turn
    r0=1;r1=1;r2=1;
    any=0;
    for (i2=0;i2<5;i2=i2+1) begin cyc(1); if (g0||g1||g2) any=1; end
    if (!any) $fatal(1,"FAIL: [REQ_REQUEST_STATE_TRANSITIONS] no grant under contention");
    r0=0; cyc(4); if (g0) $fatal(1,"FAIL: [REQ_GRANT_MASTER0] gnt0 not released");
    r1=0; cyc(4); if (g1) $fatal(1,"FAIL: [REQ_GRANT_MASTER1] gnt1 not released");
    if (!g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] gnt2 not granted");
    r2=0; cyc(4);
    if (g0||g1||g2) $fatal(1,"FAIL: [REQ_GRANT_MASTER2] gnt2 not released");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
