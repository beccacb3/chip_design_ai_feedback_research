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

  // Apply operands on negedge, hold long enough for the pipeline to settle, sample on negedge
  task run(input [63:0] a, input [63:0] b, output s, output [55:0] d, output [10:0] e);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
      s = sign; d = diff_2; e = exponent_2;
      if ((^d) === 1'bx || (^e) === 1'bx || s === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on outputs for %h - %h (sign=%b diff=%h exp=%h)", a, b, s, d, e);
    end
  endtask

  // larger-minus-smaller: magnitude result must be independent of operand order
  task swapchk(input [63:0] a, input [63:0] b);
    begin
      run(a, b, s1, d1, e1);
      run(b, a, s2, d2, e2);
      if (d1 !== d2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff differs on swap %h %h: %h vs %h", a, b, d1, d2);
      if (e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent differs on swap %h %h: %h vs %h", a, b, e1, e2);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // a>b / a<b via swap: exponent-different cases
    swapchk(64'h4008000000000000, 64'h3FF0000000000000);
    swapchk(64'h4000000000000000, 64'h3FE0000000000000);
    swapchk(64'h4010000000000000, 64'h3FF0000000000000);
    // equal exponent, mantissa decides
    swapchk(64'h3FF8000000000000, 64'h3FF0000000000000);
    swapchk(64'h3FF0000000000002, 64'h3FF0000000000001);
    // denormal operands
    swapchk(64'h0000000000000005, 64'h0000000000000001);

    // 1.5 - 1.0 = 0.5 both orders: nonzero and normalized
    run(64'h3FF8000000000000, 64'h3FF0000000000000, s1, d1, e1);
    if (d1[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] result not normalized for a>b: %h", d1);
    run(64'h3FF0000000000000, 64'h3FF8000000000000, s2, d2, e2);
    if (d2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] result not normalized for a<b: %h", d2);
    if (d1 !== d2 || e1 !== e2)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] 1.5/1.0 magnitude differs by order");

    // a == b: zero difference
    run(64'h3FF8000000000000, 64'h3FF8000000000000, s1, d1, e1);
    if (d1 !== 56'd0)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a==b diff nonzero: %h", d1);
    run(64'h4059000000000000, 64'h4059000000000000, s1, d1, e1);
    if (d1 !== 56'd0)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a==b diff nonzero (2): %h", d1);

    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule
