module tb_REQ_OUTPUT_MUX_MASTER2;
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

  task automatic chk(input [7:0] a, input [7:0] d, input s, input w);
    begin
      if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not held");
      if (g0 !== 1'b0 || g1 !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] other grant asserted");
      if (ao !== a) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o %h exp %h", ao, a);
      if (dout !== d) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o %h exp %h", dout, d);
      if (so !== s) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o %b exp %b", so, s);
      if (wo !== w) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o %b exp %b", wo, w);
    end
  endtask

  task automatic drive2(input [7:0] a, input [7:0] d, input s, input w);
    begin
      @(negedge clk);
      a2 = a; d2 = d; s2 = s; w2 = w;
      #1;
      chk(a, d, s, w);
    end
  endtask

  task automatic get_grant;
    integer n;
    begin
      n = 0;
      @(negedge clk);
      r2 = 1;
      while (g2 !== 1'b1 && n < 20) begin
        @(negedge clk);
        n = n + 1;
      end
      #1;
      if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 never asserted");
    end
  endtask

  integer i;
  initial begin
    a0 = 8'h11; d0 = 8'h22; s0 = 1; w0 = 1; r0 = 0;
    a1 = 8'h33; d1 = 8'h44; s1 = 1; w1 = 1; r1 = 0;
    a2 = 8'hA5; d2 = 8'h5A; s2 = 1; w2 = 1; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    get_grant();
    chk(8'hA5, 8'h5A, 1'b1, 1'b1);       // strobe + write
    drive2(8'hC3, 8'h3C, 1'b1, 1'b0);    // strobe, read
    drive2(8'h0F, 8'hF0, 1'b0, 1'b1);    // write, no strobe
    drive2(8'hFF, 8'h00, 1'b0, 1'b0);
    drive2(8'h00, 8'hFF, 1'b1, 1'b1);
    for (i = 0; i < 8; i = i + 1)
      drive2(8'h01 << i, ~(8'h01 << i), i[0], ~i[0]);

    // other masters change inputs, must not affect output
    @(negedge clk);
    a0 = 8'hDE; d0 = 8'hAD; s0 = 0; w0 = 0;
    a1 = 8'hBE; d1 = 8'hEF; s1 = 0; w1 = 0;
    #1;
    chk(8'h80, 8'h7F, 1'b1, 1'b0);

    // release and regrant
    @(negedge clk);
    r2 = 0;
    repeat (3) @(negedge clk);
    a2 = 8'h96; d2 = 8'h69; s2 = 1; w2 = 1;
    get_grant();
    chk(8'h96, 8'h69, 1'b1, 1'b1);

    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end
endmodule
