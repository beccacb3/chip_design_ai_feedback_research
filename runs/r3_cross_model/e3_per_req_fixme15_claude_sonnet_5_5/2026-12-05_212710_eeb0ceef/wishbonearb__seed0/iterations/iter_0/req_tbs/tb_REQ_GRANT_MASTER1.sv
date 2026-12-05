`timescale 1ns/1ps
module tb_REQ_GRANT_MASTER1;
  reg clk = 0, rst = 1;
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

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER1] %0s", m);
  endtask

  task chk_excl;
    if ((g0 + g1 + g2) > 1) fail("multiple grants");
  endtask

  task chk_mux(input [7:0] a, input [7:0] d, input s, input w);
    if (ao !== a) fail("addr_o mismatch");
    if (dout !== d) fail("data_o mismatch");
    if (so !== s) fail("stb_o mismatch");
    if (wo !== w) fail("we_o mismatch");
  endtask

  // advance one cycle, sample just before next drive point
  task tick;
    begin @(negedge clk); #1; chk_excl; end
  endtask

  task set_m1(input [7:0] a, input [7:0] d, input s, input w);
    begin a1 = a; d1 = d; s1 = s; w1 = w; end
  endtask

  integer i, n;
  reg [7:0] pa [0:3];
  reg [7:0] pd [0:3];

  initial begin
    pa[0] = 8'hA5; pd[0] = 8'h3C;
    pa[1] = 8'h5A; pd[1] = 8'hC3;
    pa[2] = 8'hFF; pd[2] = 8'h00;
    pa[3] = 8'h01; pd[3] = 8'h80;
    a0 = 8'h11; d0 = 8'h22; s0 = 1; w0 = 0;
    a2 = 8'h77; d2 = 8'h88; s2 = 1; w2 = 1;
    a1 = 8'hA5; d1 = 8'h3C; s1 = 1; w1 = 1;
    r0 = 0; r1 = 0; r2 = 0;
    rst = 1;
    repeat (3) @(negedge clk);
    rst = 0;
    tick; tick;
    if (g0 || g1 || g2) fail("unexpected grant without request");

    for (n = 0; n < 2; n = n + 1) begin
      // grant acquisition
      set_m1(pa[0], pd[0], 1, 1);
      r1 = 1;
      i = 0;
      while (!g1 && i < 8) begin tick; i = i + 1; end
      if (!g1) fail("gnt1 not asserted with req1");
      if (g0 || g2) fail("other grants with gnt1");
      chk_mux(pa[0], pd[0], 1, 1);

      // mux follows master1 inputs
      for (i = 0; i < 4; i = i + 1) begin
        set_m1(pa[i], pd[i], i[0], i[1]);
        tick;
        if (!g1) fail("gnt1 dropped while req1 high");
        chk_mux(pa[i], pd[i], i[0], i[1]);
      end
      set_m1(8'hC4, 8'h4D, 1, 1);

      // retention under contention
      if (n == 1) begin r0 = 1; r2 = 1; end
      else r2 = 1;
      for (i = 0; i < 6; i = i + 1) begin
        tick;
        if (!g1) fail("gnt1 not retained under contention");
        if (g0 || g2) fail("other grant during master1 hold");
        chk_mux(8'hC4, 8'h4D, 1, 1);
      end

      // release: next should be REQ_2 -> gnt2 even if req0 pending
      r1 = 0;
      tick;
      if (g1) begin
        tick;
        if (g1) fail("gnt1 not released after req1 low");
      end
      if (g0) fail("gnt0 granted right after master1 (expected REQ_2)");
      i = 0;
      while (!g2 && i < 3) begin tick; i = i + 1; end
      if (!g2) fail("gnt2 not granted after release of master1");
      if (g0 || g1) fail("wrong grant with gnt2");
      chk_mux(a2, d2, 1, 1);

      // release everything
      r0 = 0; r2 = 0;
      repeat (4) tick;
      if (g0 || g1 || g2) fail("grants not cleared");
    end

    // plain release without contention
    r1 = 1;
    i = 0;
    while (!g1 && i < 8) begin tick; i = i + 1; end
    if (!g1) fail("gnt1 not reacquired");
    r1 = 0;
    tick;
    if (g1) tick;
    if (g1) fail("gnt1 stuck after release");

    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
endmodule
