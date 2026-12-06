module tb_REQ_OPERAND_SELECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  // Captured selection results for ordering 1 (A>B) and ordering 2 (A<B)
  reg [10:0] el1, es1, el2, es2;
  reg [63:0] ml1, ms1, ml2, ms2;
  reg s1, s2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Apply operands at negedge and hold for the pipeline to settle
  task run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (8) @(negedge clk);
    end
  endtask

  // hi has larger magnitude, lo smaller
  task check_pair(input [63:0] hi, input [63:0] lo);
    reg [10:0] ehi, elo;
    begin
      ehi = hi[62:52];
      elo = lo[62:52];
      run(hi, lo);                       // a_greater_than_b
      s1 = sign;
      el1 = dut.exponent_large; es1 = dut.exponent_small;
      ml1 = dut.mantissa_large; ms1 = dut.mantissa_small;
      run(lo, hi);                       // a_less_than_b
      s2 = sign;
      el2 = dut.exponent_large; es2 = dut.exponent_small;
      ml2 = dut.mantissa_large; ms2 = dut.mantissa_small;

      if (el1 !== ehi) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_large wrong for A>B");
      if (es1 !== elo) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_small wrong for A>B");
      if (el2 !== ehi) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_large wrong for A<B");
      if (es2 !== elo) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_small wrong for A<B");
      if (ml1 !== ml2) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_large differs between A>B and A<B");
      if (ms1 !== ms2) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_small differs between A>B and A<B");
      if (ehi == elo) begin
        if (!(ml1 > ms1)) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_large not greater than mantissa_small");
      end
      if (s1 !== 1'b0) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign for A>B should be 0");
      if (s2 !== 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign for A<B should be 1");
    end
  endtask

  task check_equal(input [63:0] v);
    begin
      run(v, v);                         // a_equal_b
      if (dut.exponent_large !== v[62:52]) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal case exponent_large wrong");
      if (dut.exponent_small !== v[62:52]) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal case exponent_small wrong");
      if (dut.mantissa_large !== dut.mantissa_small) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal case mantissas differ");
      if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff not zero");
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (2) @(negedge clk);
    rst = 0;
    // same exponent, mantissa differs
    check_pair(64'h4000_0000_0000_0010, 64'h4000_0000_0000_0003);
    check_pair(64'h4008_0000_0000_0000, 64'h4000_0000_0000_0000);
    // differing exponents
    check_pair(64'h4010_0000_0000_0000, 64'h4000_0000_0000_0000);
    check_pair(64'h4020_0000_0000_0001, 64'h3FF0_0000_0000_0000);
    check_pair(64'h3FF8_0000_0000_0000, 64'h3FF0_0000_0000_0000);
    // equal operands
    check_equal(64'h4000_0000_0000_0005);
    check_equal(64'h3FF0_0000_0000_0000);
    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule
