module tb_REQ_OUTPUT_MUX_MASTER2;
  reg clk = 0;
  reg rst;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, r0, s1, w1, r1, s2, w2, r2;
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

  task check_out(input [7:0] ea, input [7:0] ed, input es, input ew);
    begin
      if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not asserted");
      if (ao !== ea) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o %h exp %h", ao, ea);
      if (dout !== ed) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o %h exp %h", dout, ed);
      if (so !== es) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o %b exp %b", so, es);
      if (wo !== ew) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o %b exp %b", wo, ew);
    end
  endtask

  task run_case(input [7:0] ea, input [7:0] ed, input es, input ew);
    integer i;
    reg [7:0] t;
    begin
      @(negedge clk);
      r2 = 0;
      repeat (4) @(negedge clk);
      a2 = ea; d2 = ed; s2 = es; w2 = ew;
      a0 = ~ea; d0 = ~ed; s0 = ~es; w0 = ~ew;
      a1 = ea ^ 8'h5A; d1 = ed ^ 8'hA5; s1 = ~es; w1 = ~ew;
      r2 = 1;
      i = 0;
      while (g2 !== 1'b1 && i < 20) begin
        @(negedge clk);
        i = i + 1;
      end
      if (g2 !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 never asserted");
      #1;
      check_out(ea, ed, es, ew);
      if (g0 !== 1'b0 || g1 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] other grants asserted");
      // change inputs while granted; outputs must follow master 2
      @(negedge clk);
      t = ~ea; a2 = t; t = ~ed; d2 = t; s2 = ~es; w2 = ~ew;
      #1;
      check_out(~ea, ~ed, ~es, ~ew);
      a2 = ea; d2 = ed; s2 = es; w2 = ew;
      #1;
      check_out(ea, ed, es, ew);
      @(negedge clk);
      #1;
      check_out(ea, ed, es, ew);
    end
  endtask

  initial begin
    rst = 1;
    a0 = 0; d0 = 0; a1 = 0; d1 = 0; a2 = 0; d2 = 0;
    s0 = 0; w0 = 0; r0 = 0; s1 = 0; w1 = 0; r1 = 0; s2 = 0; w2 = 0; r2 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    run_case(8'hA3, 8'h5C, 0, 0);
    run_case(8'h12, 8'h34, 1, 0);
    run_case(8'hC7, 8'h9E, 1, 1);
    run_case(8'h3D, 8'hF0, 0, 1);
    run_case(8'h00, 8'hFF, 1, 1);
    run_case(8'hFF, 8'h00, 1, 0);
    run_case(8'h81, 8'h18, 1, 1);
    r2 = 0;
    repeat (3) @(negedge clk);
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end
endmodule
