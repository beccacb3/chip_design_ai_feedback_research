module tb_REQ_OUTPUT_MUX_MASTER1;
  reg clk = 0;
  reg rst = 1;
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

  task automatic chk(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g1 !== 1'b1 || g0 !== 1'b0 || g2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] grant not exclusive to master 1");
      if (ao !== ea)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o %h != %h", ao, ea);
      if (dout !== ed)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o %h != %h", dout, ed);
      if (so !== es)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o %b != %b", so, es);
      if (wo !== ew)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o %b != %b", wo, ew);
    end
  endtask

  integer i, k;
  reg [7:0] pa, pd;

  initial begin
    a0 = 8'hA0; d0 = 8'hD0; s0 = 1; w0 = 1; r0 = 0;
    a1 = 8'h11; d1 = 8'h22; s1 = 0; w1 = 0; r1 = 0;
    a2 = 8'hA2; d2 = 8'hD2; s2 = 1; w2 = 1; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    r1 = 1;
    k = 0;
    while (g1 !== 1'b1 && k < 10) begin
      @(negedge clk);
      k = k + 1;
    end
    if (g1 !== 1'b1)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 never asserted");

    // Initial values: strobe 0, write 0
    chk(8'h11, 8'h22, 1'b0, 1'b0);

    // Strobe and write each toggled
    s1 = 1; #1; chk(8'h11, 8'h22, 1'b1, 1'b0);
    w1 = 1; #1; chk(8'h11, 8'h22, 1'b1, 1'b1);
    s1 = 0; #1; chk(8'h11, 8'h22, 1'b0, 1'b1);
    w1 = 0; #1; chk(8'h11, 8'h22, 1'b0, 1'b0);

    // Patterns with distinct data; other masters carry different values
    for (i = 0; i < 12; i = i + 1) begin
      pa = 8'h35 + i * 8'h1B;
      pd = 8'hC9 - i * 8'h0F;
      a1 = pa; d1 = pd; s1 = i[0]; w1 = i[1];
      a0 = ~pa; d0 = ~pd; s0 = ~i[0]; w0 = ~i[1];
      a2 = pa ^ 8'h5A; d2 = pd ^ 8'hA5; s2 = ~i[0]; w2 = ~i[1];
      @(negedge clk);
      chk(pa, pd, i[0], i[1]);
    end

    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end
endmodule
