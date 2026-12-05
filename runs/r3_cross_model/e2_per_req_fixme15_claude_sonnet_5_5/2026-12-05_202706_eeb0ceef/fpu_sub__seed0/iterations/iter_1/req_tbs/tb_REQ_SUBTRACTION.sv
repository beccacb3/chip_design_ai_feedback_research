module tb_REQ_SUBTRACTION;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  reg [55:0] d_175_125, d_4_1, d_neg, d_pos;
  reg s_pos, s_neg;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
    end
  endtask

  task check_known;
    begin
      if ((^diff_2) === 1'bx) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on diff_2");
      if ((^exponent_2) === 1'bx) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on exponent_2");
      if ((^sign) === 1'bx) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on sign");
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 3'b001;
    repeat (3) @(negedge clk);
    rst = 0;

    // Unequal first so output is nonzero
    apply(64'h3FFC000000000000, 64'h3FF4000000000000); // 1.75 - 1.25
    check_known;
    if (diff_2 === 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for unequal operands");
    if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for a>b");
    d_175_125 = diff_2;

    // Equal operands -> zero difference
    apply(64'h4008000000000000, 64'h4008000000000000);
    check_known;
    if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff nonzero");

    // Unequal again, then equal 1.0
    apply(64'h4010000000000000, 64'h3FF0000000000000); // 4 - 1
    check_known;
    if (diff_2 === 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for 4-1");
    if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign for 4-1");
    d_4_1 = diff_2;
    if (d_4_1 === d_175_125) $fatal(1, "FAIL: [REQ_SUBTRACTION] different operands gave same diff");

    apply(64'h3FF0000000000000, 64'h3FF0000000000000);
    check_known;
    if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal 1.0 diff nonzero");

    // Symmetry: a-b vs b-a
    apply(64'h4014000000000000, 64'h4000000000000000); // 5 - 2
    check_known;
    d_pos = diff_2; s_pos = sign;
    if (d_pos === 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for 5-2");
    if (s_pos !== 1'b0) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign for 5-2");
    apply(64'h4000000000000000, 64'h4014000000000000); // 2 - 5
    check_known;
    d_neg = diff_2; s_neg = sign;
    if (s_neg !== 1'b1) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for a<b");
    if (d_neg !== d_pos) $fatal(1, "FAIL: [REQ_SUBTRACTION] magnitude mismatch for swapped operands");

    // Same exponent, swapped
    apply(64'h3FF4000000000000, 64'h3FFC000000000000);
    check_known;
    if (sign !== 1'b1) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for 1.25-1.75");
    if (diff_2 !== d_175_125) $fatal(1, "FAIL: [REQ_SUBTRACTION] swapped same-exp magnitude mismatch");

    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule
