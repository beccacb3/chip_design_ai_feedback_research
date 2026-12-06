module tb_REQ_OPERAND_SELECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg s1, s2;
  reg [55:0] d1, d2;
  reg [10:0] e1, e2;

  task run(input [63:0] a, input [63:0] b, output s, output [55:0] d, output [10:0] e);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (4) @(negedge clk);
      s = sign; d = diff_2; e = exponent_2;
    end
  endtask

  task swapchk(input [63:0] a, input [63:0] b, input expect_sign_toggle);
    begin
      run(a, b, s1, d1, e1);
      run(b, a, s2, d2, e2);
      if (d1 !== d2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff differs on swap %h %h", a, b);
      if (e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent differs on swap %h %h", a, b);
      if (expect_sign_toggle && (s1 === s2))
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign did not toggle on swap %h %h", a, b);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // a > b: larger exponent, and equal exponent with larger mantissa
    swapchk(64'h4008000000000000, 64'h3FF0000000000000, 1);
    swapchk(64'h3FF8000000000000, 64'h3FF0000000000000, 1);
    swapchk(64'h4000000000000000, 64'h3FE0000000000000, 1);
    // a < b cases (swapped order of the above plus new ones)
    swapchk(64'h3FF0000000000000, 64'h4010000000000000, 1);
    swapchk(64'h3FF0000000000001, 64'h3FF0000000000002, 1);
    swapchk(64'h0000000000000001, 64'h0000000000000005, 1);

    // 1.5 - 1.0 = 0.5: normalized, MSB set
    run(64'h3FF8000000000000, 64'h3FF0000000000000, s1, d1, e1);
    if (d1[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] result not normalized for a>b");
    run(64'h3FF0000000000000, 64'h3FF8000000000000, s2, d2, e2);
    if (d2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] result not normalized for a<b");

    // a == b: zero difference
    run(64'h3FF8000000000000, 64'h3FF8000000000000, s1, d1, e1);
    if (d1 !== 56'd0)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a==b diff nonzero");
    run(64'h4059000000000000, 64'h4059000000000000, s1, d1, e1);
    if (d1 !== 56'd0)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a==b diff nonzero (2)");

    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule
