`timescale 1ns/1ps
module tb_REQ_GRANT_MASTER0;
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

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", m);
  endtask

  task cyc(input integer n);
    integer i;
    begin for(i=0;i<n;i=i+1) @(negedge clk); end
  endtask

  task chk_mux0;
    begin
      if(ao!==a0) fail("addr_o mismatch");
      if(dout!==d0) fail("data_o mismatch");
      if(so!==s0) fail("stb_o mismatch");
      if(wo!==w0) fail("we_o mismatch");
    end
  endtask

  task do_reset;
    begin
      @(negedge clk); r0=0;r1=0;r2=0; rst=1;
      cyc(3); rst=0; cyc(1);
    end
  endtask

  initial begin
    @(negedge clk);
    do_reset;
    if(g0!==0||g1!==0||g2!==0) fail("grants not idle");

    // Grant acquisition
    r0=1; cyc(3);
    if(g0!==1) fail("gnt0 not asserted");
    if(g1!==0||g2!==0) fail("other grants asserted");
    chk_mux0;

    // Retention under contention and input tracking
    r1=1; r2=1;
    a0=8'hA5; d0=8'h5A; s0=0; w0=0; cyc(1); chk_mux0;
    repeat(6) begin
      cyc(1);
      if(g0!==1) fail("gnt0 lost under contention");
      if(g1!==0||g2!==0) fail("other grant under contention");
      a0=a0+8'h13; d0=d0^8'hF0; s0=~s0; w0=~w0; #1; chk_mux0;
    end
    cyc(2);
    if(g0!==1) fail("gnt0 not held");

    // Release: goes to REQ_1, so master 1 wins over 2
    r0=0; cyc(1);
    cyc(3);
    if(g0!==0) fail("gnt0 not released");
    if(g1!==1) fail("gnt1 not granted after release");
    if(g2!==0) fail("gnt2 asserted");
    if(ao!==a1||dout!==d1) fail("mux not master1");

    // Release without contention
    do_reset;
    r0=1; cyc(3);
    if(g0!==1) fail("gnt0 not re-acquired");
    r1=0; r2=0; cyc(3);
    if(g0!==1) fail("gnt0 dropped alone");
    r0=0; cyc(3);
    if(g0!==0||g1!==0||g2!==0) fail("grants not idle after release");

    // Short request pulse
    r0=1; cyc(3);
    if(g0!==1) fail("gnt0 not granted again");
    chk_mux0;
    r0=0; cyc(3);
    if(g0!==0) fail("gnt0 stuck");

    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end
endmodule
