`timescale 1ns/1ps
module tb_REQ_GRANT_MASTER2;
  reg clk = 0, rst = 1;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, r0, s1, w1, r1, s2, w2, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  // one-hot check every cycle
  always @(posedge clk) begin
    #1;
    if (!rst && ((g0 + g1 + g2) > 1))
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] more than one grant asserted");
  end

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %0s", m);
  endtask

  task chk_mux2;
    begin
      if (ao !== a2) fail("addr_o not master2");
      if (dout !== d2) fail("data_o not master2");
      if (so !== s2) fail("stb_o not master2");
      if (wo !== w2) fail("we_o not master2");
    end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; r0 = 0; r1 = 0; r2 = 0;
      repeat (3) @(negedge clk);
      rst = 0;
      @(negedge clk);
      if (g0 || g1 || g2) fail("grant after reset");
    end
  endtask

  task get_grant2;
    integer i;
    begin
      @(negedge clk);
      r2 = 1;
      i = 0;
      while (g2 !== 1'b1 && i < 12) begin
        @(negedge clk);
        i = i + 1;
      end
      if (g2 !== 1'b1) fail("gnt2 not acquired");
      if (g0 || g1) fail("other grant with gnt2");
    end
  endtask

  task release2_expect(input exp0);
    integer i;
    begin
      @(negedge clk);
      r2 = 0;
      i = 0;
      @(negedge clk);
      while (g2 !== 1'b0 && i < 4) begin
        @(negedge clk);
        i = i + 1;
      end
      if (g2 !== 1'b0) fail("gnt2 not released");
      if (exp0) begin
        i = 0;
        while (g0 !== 1'b1 && i < 4) begin
          @(negedge clk);
          i = i + 1;
        end
        if (g0 !== 1'b1) fail("did not go to REQ_0 / gnt0 after release");
        if (g1) fail("gnt1 granted before gnt0");
      end
    end
  endtask

  integer k, t;
  initial begin
    a0 = 8'h11; d0 = 8'h12; s0 = 0; w0 = 0; r0 = 0;
    a1 = 8'h21; d1 = 8'h22; s1 = 0; w1 = 1; r1 = 0;
    a2 = 8'h31; d2 = 8'h32; s2 = 1; w2 = 1; r2 = 0;
    repeat (2) @(negedge clk);
    do_reset;

    // grant with request, no contention
    get_grant2;
    chk_mux2;
    // retention, changing master2 inputs
    for (k = 0; k < 8; k = k + 1) begin
      a2 = 8'h40 + k; d2 = 8'hA0 + k; s2 = k[0]; w2 = ~k[0];
      @(negedge clk);
      if (g2 !== 1'b1) fail("gnt2 dropped while req2 held");
      chk_mux2;
    end
    release2_expect(0);
    repeat (2) @(negedge clk);

    // contention: hold req2 while req0/req1 asserted
    do_reset;
    get_grant2;
    r0 = 1; r1 = 1;
    for (k = 0; k < 10; k = k + 1) begin
      a0 = $random; d0 = $random; a1 = $random; d1 = $random;
      s0 = $random; s1 = $random; w0 = $random; w1 = $random;
      @(negedge clk);
      if (g2 !== 1'b1) fail("gnt2 lost under contention");
      if (g0 || g1) fail("other grant under contention");
      chk_mux2;
    end
    // release: must go to REQ_0, gnt0 wins over gnt1
    release2_expect(1);
    if (g2) fail("gnt2 reasserted");

    // repeat acquisitions
    for (t = 0; t < 3; t = t + 1) begin
      do_reset;
      a2 = $random; d2 = $random; s2 = 1; w2 = t[0];
      get_grant2;
      chk_mux2;
      repeat (3) @(negedge clk);
      if (g2 !== 1'b1) fail("gnt2 not held");
      release2_expect(0);
    end

    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end
endmodule
