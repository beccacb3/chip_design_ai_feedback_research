module tb_REQ_SUBTRACTION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  reg [55:0] d_eq, d_15, d_20, d_30, d_r;
  reg [10:0] e_eq, e_15, e_20, e_30, e_r;
  reg        s_eq, s_15, s_20, s_30, s_r;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (8) @(negedge clk);
      if ((^diff_2) === 1'bx || (^exponent_2) === 1'bx || (^sign) === 1'bx)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] X/Z on outputs a=%h b=%h d=%h e=%h s=%b",
               a, b, diff_2, exponent_2, sign);
    end
  endtask

  task check_eq_same(input [63:0] a);
    begin
      apply(a, a);
      if (diff_2 !== d_eq || exponent_2 !== e_eq)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands output not consistent: d=%h e=%h exp d=%h e=%h",
               diff_2, exponent_2, d_eq, e_eq);
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;

    // equal operands: record reference output
    apply(64'h4008000000000000, 64'h4008000000000000);
    d_eq = diff_2; e_eq = exponent_2; s_eq = sign;
    check_eq_same(64'h3FF0000000000000);
    check_eq_same(64'hC014000000000000);
    check_eq_same(64'h4000000000000000);
    check_eq_same(64'h4008000000000000);

    // 1.5 - 1.0 positive
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    d_15 = diff_2; e_15 = exponent_2; s_15 = sign;
    if (s_15 !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 1.5-1.0, got %b", s_15);
    if (d_15 === d_eq && e_15 === e_eq)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.5-1.0 same as equal-operand result d=%h e=%h", d_15, e_15);

    // 1.0 - 1.5: same magnitude, negative
    apply(64'h3FF0000000000000, 64'h3FF8000000000000);
    d_r = diff_2; e_r = exponent_2; s_r = sign;
    if (s_r !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for 1.0-1.5, got %b", s_r);
    if (d_r !== d_15 || e_r !== e_15)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.0-1.5 magnitude differs: d=%h e=%h vs d=%h e=%h",
             d_r, e_r, d_15, e_15);

    // 2.0 - 1.0 positive, differing exponents
    apply(64'h4000000000000000, 64'h3FF0000000000000);
    d_20 = diff_2; e_20 = exponent_2; s_20 = sign;
    if (s_20 !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 2.0-1.0, got %b", s_20);
    if (d_20 === d_eq && e_20 === e_eq)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 2.0-1.0 same as equal-operand result");
    if (d_20 === d_15 && e_20 === e_15)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 2.0-1.0 same as 1.5-1.0 (d=%h e=%h)", d_20, e_20);

    // 3.0 - 1.0 positive
    apply(64'h4008000000000000, 64'h3FF0000000000000);
    d_30 = diff_2; e_30 = exponent_2; s_30 = sign;
    if (s_30 !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 3.0-1.0, got %b", s_30);
    if (d_30 === d_eq && e_30 === e_eq)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 3.0-1.0 same as equal-operand result");
    if (d_30 === d_20 && e_30 === e_20)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 3.0-1.0 same as 2.0-1.0 (d=%h e=%h)", d_30, e_30);

    // reversed 1.0-3.0: same magnitude, negative
    apply(64'h3FF0000000000000, 64'h4008000000000000);
    if (sign !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for 1.0-3.0, got %b", sign);
    if (diff_2 !== d_30 || exponent_2 !== e_30)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.0-3.0 magnitude differs from 3.0-1.0");

    // equal operands again after nonzero result
    check_eq_same(64'h4000000000000000);

    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule
