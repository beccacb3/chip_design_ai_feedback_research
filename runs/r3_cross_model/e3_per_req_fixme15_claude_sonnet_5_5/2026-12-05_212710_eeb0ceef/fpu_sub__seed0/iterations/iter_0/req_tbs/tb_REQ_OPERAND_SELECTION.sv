module tb_REQ_OPERAND_SELECTION;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg s1, s2;
  reg [55:0] d1, d2;
  reg [10:0] e1, e2;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (5) @(negedge clk);
    end
  endtask

  // a_op != b_op: check sign rule and swap symmetry
  task chk_ne(input [63:0] a, input [63:0] b, input a_gt);
    reg exp_sign;
    begin
      apply(a, b);
      s1 = sign; d1 = diff_2; e1 = exponent_2;
      apply(b, a);
      s2 = sign; d2 = diff_2; e2 = exponent_2;
      exp_sign = a_gt ? a[63] : ~a[63];
      if (s1 !== exp_sign)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] wrong sign for a-b %h %h", a, b);
      if (s2 !== ~exp_sign)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] wrong sign for swapped %h %h", a, b);
      if (d1 !== d2 || e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] magnitude differs on swap %h %h", a, b);
      if (^d1 === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on diff");
    end
  endtask

  task chk_eq(input [63:0] a);
    begin
      apply(a, a);
      if (diff_2 !== 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff nonzero %h", a);
      if (sign !== a[63])
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands sign %h", a);
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    // a > b by exponent (positive)
    chk_ne(64'h4010000000000000, 64'h3FF0000000000000, 1);
    // a > b by mantissa, same exponent
    chk_ne(64'h3FF8000000000000, 64'h3FF4000000000000, 1);
    // a < b by exponent
    chk_ne(64'h3FF0000000000000, 64'h4010000000000000, 0);
    // a < b by mantissa
    chk_ne(64'h3FF2000000000000, 64'h3FFA000000000000, 0);
    // a > b, negative sign
    chk_ne(64'hC010000000000000, 64'hBFF0000000000000, 1);
    chk_ne(64'hBFF8000000000000, 64'hBFF4000000000000, 1);
    // a < b, negative sign
    chk_ne(64'hBFF0000000000000, 64'hC010000000000000, 0);
    // large exponent gap
    chk_ne(64'h4340000000000000, 64'h3CB0000000000000, 1);
    // equal cases
    chk_eq(64'h3FF0000000000000);
    chk_eq(64'hBFF8000000000000);
    chk_eq(64'h4123456789ABCDEF);
    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule
