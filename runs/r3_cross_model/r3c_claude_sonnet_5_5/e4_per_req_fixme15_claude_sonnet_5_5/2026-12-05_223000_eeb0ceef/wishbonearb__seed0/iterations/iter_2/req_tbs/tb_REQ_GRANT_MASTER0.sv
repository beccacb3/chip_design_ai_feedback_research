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

  task fail(input [511:0] m);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %0s", m);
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
    $finish;
  end
endmodule
