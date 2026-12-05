module tb_REQ_OPERAND_SELECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  reg s1, s2;
  reg [55:0] d1, d2;
  reg [10:0] e1, e2;
  integer i;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (4) @(negedge clk);
    end
  endtask

  task cap_ab;
    begin
      s1 = sign; d1 = diff_2; e1 = exponent_2;
    end
  endtask

  // larger/smaller positive magnitude pair
  task check_pair(input [63:0] big, input [63:0] small);
    begin
      run(big, small);
      cap_ab;
      if (s1 !== 1'b0) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign for A>B should be 0");
      run(small, big);
      s2 = sign; d2 = diff_2; e2 = exponent_2;
      if (s2 !== 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign for A<B should be 1");
      if (d1 !== d2) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff mismatch between A>B and A<B");
      if (e1 !== e2) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent mismatch between A>B and A<B");
      if (d1 === 56'd0) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] unexpected zero diff");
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
    run(64'h4000_0000_0000_0005, 64'h4000_0000_0000_0005);
    if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff not zero");
    run(64'h3FF0_0000_0000_0000, 64'h3FF0_0000_0000_0000);
    if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff not zero (2)");
    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule
