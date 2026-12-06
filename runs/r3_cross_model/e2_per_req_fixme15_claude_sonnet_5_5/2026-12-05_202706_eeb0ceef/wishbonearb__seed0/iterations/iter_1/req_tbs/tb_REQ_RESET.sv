module tb_REQ_RESET;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2;
  reg r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task automatic cyc;
    begin
      @(negedge clk);
    end
  endtask

  task automatic chk_reset_state(input [255:0] tag);
    begin
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] grants not deasserted (%0s) g=%b%b%b", tag, g0, g1, g2);
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0)
        $fatal(1, "FAIL: [REQ_RESET] mux not selecting master 0 (%0s)", tag);
    end
  endtask

  task automatic scen(input integer m);
    integer i;
    reg ok;
    begin
      // start from reset, then release with only master m requesting
      rst = 1; r0 = 0; r1 = 0; r2 = 0;
      cyc; cyc;
      rst = 0;
      r0 = (m == 0); r1 = (m == 1); r2 = (m == 2);
      ok = 0;
      for (i = 0; i < 8 && !ok; i = i + 1) begin
        cyc;
        if ((m == 0 && g0 === 1'b1) || (m == 1 && g1 === 1'b1) || (m == 2 && g2 === 1'b1)) ok = 1;
      end
      if (!ok) $fatal(1, "FAIL: [REQ_RESET] master %0d never granted before reset", m);
      // assert reset while granted, request held
      rst = 1;
      cyc;
      chk_reset_state("reset with request held");
      cyc;
      chk_reset_state("reset held, request still active");
      // reset with no requests
      r0 = 0; r1 = 0; r2 = 0;
      cyc;
      chk_reset_state("reset no requests");
      // release with only req0: should enter REQ_0 and grant master 0
      rst = 0; r0 = 1;
      ok = 0;
      for (i = 0; i < 3 && !ok; i = i + 1) begin
        cyc;
        if (g0 === 1'b1) ok = 1;
      end
      if (!ok) $fatal(1, "FAIL: [REQ_RESET] not in REQ_0 after reset (m=%0d)", m);
      if (g1 !== 1'b0 || g2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] extra grant after reset");
      r0 = 0;
      cyc; cyc;
    end
  endtask

  integer k;
  initial begin
    rst = 1;
    a0 = 8'hA1; a1 = 8'hB2; a2 = 8'hC3;
    d0 = 8'h11; d1 = 8'h22; d2 = 8'h33;
    s0 = 1; s1 = 0; s2 = 1;
    w0 = 1; w1 = 1; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    cyc; cyc;
    chk_reset_state("initial reset");
    // all requests active during reset
    r0 = 1; r1 = 1; r2 = 1;
    cyc; cyc;
    chk_reset_state("reset all requests");
    for (k = 0; k < 3; k = k + 1) scen(k);
    // repeat with different master-0 values
    a0 = 8'h5A; d0 = 8'hA5; s0 = 0; w0 = 0;
    for (k = 0; k < 3; k = k + 1) scen(k);
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
