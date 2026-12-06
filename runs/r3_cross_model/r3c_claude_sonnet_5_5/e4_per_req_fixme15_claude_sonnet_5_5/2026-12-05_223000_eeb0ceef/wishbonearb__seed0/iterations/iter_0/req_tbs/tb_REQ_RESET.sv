module tb_REQ_RESET;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task chk_reset(input [2:0] rq);
    begin
      if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] grants not deasserted in reset, req=%b", rq);
      if (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0)
        $fatal(1, "FAIL: [REQ_RESET] mux not selecting master 0, req=%b", rq);
    end
  endtask

  task do_reset(input [2:0] rq);
    integer i;
    begin
      @(negedge clk);
      rst = 1; {r2, r1, r0} = rq;
      for (i = 0; i < 3; i = i + 1) begin
        @(negedge clk);
        chk_reset(rq);
      end
    end
  endtask

  task check_priority_after_release;
    integer i;
    reg seen;
    begin
      @(negedge clk);
      rst = 0; r0 = 1; r1 = 1; r2 = 1;
      seen = 0;
      for (i = 0; i < 4; i = i + 1) begin
        @(negedge clk);
        if (g1 === 1'b1 || g2 === 1'b1)
          $fatal(1, "FAIL: [REQ_RESET] lower priority granted first after reset");
        if (g0 === 1'b1) seen = 1;
      end
      if (!seen) $fatal(1, "FAIL: [REQ_RESET] gnt0 not granted after reset (REQ_0 state)");
    end
  endtask

  task get_grant1;
    integer i;
    reg seen;
    begin
      @(negedge clk);
      rst = 0; r0 = 0; r1 = 1; r2 = 0;
      seen = 0;
      for (i = 0; i < 6; i = i + 1) begin
        @(negedge clk);
        if (g1 === 1'b1) seen = 1;
      end
      if (!seen) $fatal(1, "FAIL: [REQ_RESET] setup: gnt1 never granted");
    end
  endtask

  integer k;
  initial begin
    rst = 1; r0 = 0; r1 = 0; r2 = 0;
    a0 = 8'hA0; a1 = 8'hA1; a2 = 8'hA2;
    d0 = 8'hD0; d1 = 8'hD1; d2 = 8'hD2;
    s0 = 1; s1 = 0; s2 = 1; w0 = 1; w1 = 1; w2 = 0;

    // reset_active and with each master requesting
    for (k = 0; k < 8; k = k + 1) begin
      do_reset(k[2:0]);
      check_priority_after_release;
    end

    // reset while a master is granted
    get_grant1;
    do_reset(3'b010);
    @(negedge clk);
    chk_reset(3'b010);

    // with different master0 inputs, mux still follows master 0
    a0 = 8'h55; d0 = 8'hAA; s0 = 0; w0 = 0;
    do_reset(3'b100);
    @(negedge clk);
    chk_reset(3'b100);

    // reset from master 2 grant
    @(negedge clk);
    rst = 0; r0 = 0; r1 = 0; r2 = 1;
    repeat (6) @(negedge clk);
    if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] setup: gnt2 never granted");
    do_reset(3'b100);

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
