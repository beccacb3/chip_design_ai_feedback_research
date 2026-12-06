module tb_REQ_OUTPUT_MUX_MASTER1;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
  wire g0, g1, g2;
  wire [7:0] ao, dout;
  wire so, wo;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task automatic chk(input string tag);
    if (!g1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not asserted %s", tag);
    if (ao !== a1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch %s", tag);
    if (dout !== d1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch %s", tag);
    if (so !== s1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch %s", tag);
    if (wo !== w1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch %s", tag);
  endtask

  task automatic run(input [7:0] ad, input [7:0] da, input st, input we);
    integer i;
    reg got;
    begin
      @(negedge clk);
      a1 = ad; d1 = da; s1 = st; w1 = we;
      a0 = ~ad; d0 = ~da; s0 = ~st; w0 = ~we;
      a2 = ad ^ 8'h5A; d2 = da ^ 8'hA5; s2 = ~st; w2 = ~we;
      r0 = 0; r2 = 0; r1 = 1;
      got = 0;
      for (i = 0; i < 10 && !got; i = i + 1) begin
        @(negedge clk);
        if (g1) got = 1;
      end
      if (!got) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] no grant to master 1");
      if (g0 || g2) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] extra grant");
      chk("initial");
      repeat (2) begin
        @(negedge clk);
        chk("held");
      end
      // change master 1 inputs while granted
      a1 = ~ad; d1 = da ^ 8'hFF ^ 8'h0F; s1 = ~st; w1 = ~we;
      #1 chk("changed");
      @(negedge clk);
      chk("changed held");
      r1 = 0;
      repeat (4) @(negedge clk);
    end
  endtask

  integer k;
  initial begin
    rst = 1; r0 = 0; r1 = 0; r2 = 0;
    a0 = 0; a1 = 0; a2 = 0; d0 = 0; d1 = 0; d2 = 0;
    s0 = 0; s1 = 0; s2 = 0; w0 = 0; w1 = 0; w2 = 0;
    repeat (3) @(posedge clk);
    @(negedge clk); rst = 0;
    repeat (2) @(negedge clk);
    run(8'hA1, 8'h3C, 1, 1);
    run(8'h12, 8'h34, 1, 0);
    run(8'h56, 8'h78, 0, 1);
    run(8'hFF, 8'h00, 0, 0);
    run(8'h00, 8'hFF, 1, 1);
    for (k = 0; k < 8; k = k + 1)
      run(8'h11 * k + 8'h07, 8'h23 * k + 8'h91, k[0], k[1]);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end
endmodule
