module tb_REQ_RESET;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task check_reset(input [255:0] name);
    begin
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] grants not deasserted: %b%b%b (%0s)", g0, g1, g2, name);
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0)
        $fatal(1, "FAIL: [REQ_RESET] mux not selecting master 0 (%0s)", name);
    end
  endtask

  // Bring master m into grant, then reset while req held.
  task run_case(input integer m);
    begin
      @(negedge clk);
      rst = 0; r0 = (m==0); r1 = (m==1); r2 = (m==2);
      repeat (5) @(negedge clk);
      // Assert reset with request still held
      rst = 1;
      @(negedge clk);
      @(negedge clk);
      check_reset("reset with request");
      @(negedge clk);
      check_reset("reset held");
      // Release reset with no requests: stay idle
      r0 = 0; r1 = 0; r2 = 0;
      @(negedge clk);
      rst = 0;
      repeat (3) @(negedge clk);
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] grant asserted without request after reset");
    end
  endtask

  integer m;
  initial begin
    a0 = 8'hA0; a1 = 8'hA1; a2 = 8'hA2;
    d0 = 8'h10; d1 = 8'h21; d2 = 8'h32;
    s0 = 1; s1 = 0; s2 = 1;
    w0 = 1; w1 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    rst = 1;
    repeat (2) @(negedge clk);
    @(negedge clk);
    check_reset("reset_active");
    @(negedge clk);
    check_reset("reset_active again");
    for (m = 0; m < 3; m = m + 1) run_case(m);

    // After reset, REQ_0 state: only req0 asserted must be granted to master 0
    rst = 1;
    @(negedge clk); @(negedge clk);
    check_reset("final reset");
    rst = 0; r0 = 1;
    repeat (3) @(negedge clk);
    if (g0 !== 1'b1 || g1 !== 1'b0 || g2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_RESET] master 0 not granted after reset (REQ_0 state)");
    if (ao !== a0 || dout !== d0)
      $fatal(1, "FAIL: [REQ_RESET] mux not master 0 on grant");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
