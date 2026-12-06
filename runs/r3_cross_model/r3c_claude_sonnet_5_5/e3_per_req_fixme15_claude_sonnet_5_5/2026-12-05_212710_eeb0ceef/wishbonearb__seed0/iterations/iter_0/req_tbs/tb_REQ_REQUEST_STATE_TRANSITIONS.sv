module tb_REQ_REQUEST_STATE_TRANSITIONS;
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
    $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s", m);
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
    $finish;
  end
endmodule
