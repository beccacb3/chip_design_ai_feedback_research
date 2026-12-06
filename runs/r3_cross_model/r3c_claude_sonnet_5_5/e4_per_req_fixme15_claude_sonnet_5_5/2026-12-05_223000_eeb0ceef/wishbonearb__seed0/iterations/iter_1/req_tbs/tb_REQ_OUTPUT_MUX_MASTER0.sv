module tb_REQ_OUTPUT_MUX_MASTER0;
  reg clk = 0, rst = 1;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, s1, w1, s2, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task check(input [7:0] a, input [7:0] d, input s, input w);
    begin
      #1;
      if (ao !== a) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o %h expected %h", ao, a);
      if (dout !== d) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o %h expected %h", dout, d);
      if (so !== s) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch");
      if (wo !== w) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch");
    end
  endtask

  task scen(input [7:0] a, input [7:0] d, input s, input w);
    integer i;
    begin
      @(negedge clk);
      a0 = a; d0 = d; s0 = s; w0 = w;
      a1 = ~a; d1 = ~d; s1 = ~s; w1 = ~w;
      a2 = a ^ 8'h5A; d2 = d ^ 8'hA5; s2 = ~s; w2 = ~w;
      r0 = 1; r1 = 0; r2 = 0;
      i = 0;
      while (g0 !== 1'b1 && i < 10) begin @(negedge clk); i = i + 1; end
      if (g0 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 not asserted");
      check(a, d, s, w);
      // live change of master 0 inputs while granted
      a0 = ~a; d0 = ~d; s0 = ~s; w0 = ~w;
      check(~a, ~d, ~s, ~w);
      a0 = a; d0 = d; s0 = s; w0 = w;
      check(a, d, s, w);
      // release
      @(negedge clk);
      r0 = 0;
      repeat (4) @(negedge clk);
    end
  endtask

  initial begin
    a0 = 0; d0 = 0; a1 = 0; d1 = 0; a2 = 0; d2 = 0;
    s0 = 0; w0 = 0; s1 = 0; w1 = 0; s2 = 0; w2 = 0;
    r0 = 0; r1 = 0; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // mux_selects_master0
    scen(8'h12, 8'h34, 0, 0);
    scen(8'hFF, 8'h00, 0, 0);
    // with strobe
    scen(8'hA3, 8'h5C, 1, 0);
    // write
    scen(8'h3C, 8'hC3, 1, 1);
    // distinct data
    scen(8'h01, 8'h80, 0, 1);
    scen(8'h80, 8'h01, 1, 1);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    $finish;
  end
endmodule
