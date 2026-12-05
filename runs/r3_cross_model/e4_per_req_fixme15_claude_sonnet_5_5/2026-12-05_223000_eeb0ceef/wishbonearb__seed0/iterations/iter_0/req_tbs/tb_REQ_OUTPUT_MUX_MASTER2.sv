module tb_REQ_OUTPUT_MUX_MASTER2;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, r0, s1, w1, r1, s2, w2, r2;
  wire g0, g1, g2;
  wire [7:0] ao, dout;
  wire so, wo;
  integer i, k;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task check_out;
    begin
      if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not asserted");
      if (g0 !== 1'b0 || g1 !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] other grants asserted");
      if (ao !== a2) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o mismatch %h vs %h", ao, a2);
      if (dout !== d2) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o mismatch %h vs %h", dout, d2);
      if (so !== s2) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o mismatch");
      if (wo !== w2) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o mismatch");
    end
  endtask

  task drive(input [7:0] A2, input [7:0] D2, input S2, input W2);
    begin
      a2 = A2; d2 = D2; s2 = S2; w2 = W2;
      a0 = ~A2; d0 = ~D2; s0 = ~S2; w0 = ~W2;
      a1 = A2 ^ 8'h5A; d1 = D2 ^ 8'hA5; s1 = ~S2; w1 = ~W2;
    end
  endtask

  task release_req;
    begin
      @(negedge clk);
      r2 = 0;
      k = 0;
      while (g2 !== 1'b0 && k < 10) begin @(negedge clk); k = k + 1; end
      if (g2 !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not released");
      repeat (4) @(negedge clk);
    end
  endtask

  task get_grant;
    begin
      @(negedge clk);
      r2 = 1;
      k = 0;
      while (g2 !== 1'b1 && k < 20) begin @(negedge clk); k = k + 1; end
      if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 never asserted");
    end
  endtask

  initial begin
    r0 = 0; r1 = 0; r2 = 0;
    drive(8'h00, 8'h00, 0, 0);
    rst = 1;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    for (i = 0; i < 4; i = i + 1) begin
      drive(8'hC3 + i, 8'h3C + i * 7, i[0], i[1]);
      get_grant;
      check_out;
      // change inputs while granted
      drive(8'h11 * (i + 1), 8'hE7 - i, ~i[0], ~i[1]);
      #1; check_out;
      drive(8'hA0 + i, 8'h0F + i, i[1], i[0]);
      #1; check_out;
      release_req;
    end

    for (i = 0; i < 20; i = i + 1) begin
      drive($random, $random, $random, $random);
      get_grant;
      check_out;
      drive($random, $random, $random, $random);
      #1; check_out;
      release_req;
    end

    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end
endmodule
