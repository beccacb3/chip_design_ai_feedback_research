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

  // Apply operands on negedge, let pipeline settle, sample on negedge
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

  // Larger-minus-smaller: magnitude independent of operand order, result nonzero
  task swapchk(input [63:0] a, input [63:0] b);
    begin
      run(a, b, s1, d1, e1);
      run(b, a, s2, d2, e2);
      if (d1 !== d2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff differs on swap %h %h: %h vs %h", a, b, d1, d2);
      if (e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent differs on swap %h %h: %h vs %h", a, b, e1, e2);
      if (d1 === 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] unequal operands %h %h gave zero diff", a, b);
      if (d1[55:54] === 2'b00)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff not normalized for %h %h: %h", a, b, d1);
    end
  endtask

  task eqchk(input [63:0] a);
    begin
      run(a, a, s1, d1, e1);
      if (d1 !== 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a==b diff nonzero for %h: %h", a, d1);
    end
  endtask

  reg [63:0] va [0:9];
  reg [63:0] vb [0:9];
  integer i;

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    va[0] = 64'h4008000000000000; vb[0] = 64'h3FF0000000000000;
    va[1] = 64'h4000000000000000; vb[1] = 64'h3FE0000000000000;
    va[2] = 64'h4010000000000000; vb[2] = 64'h3FF0000000000000;
    va[3] = 64'h3FF8000000000000; vb[3] = 64'h3FF0000000000000;
    va[4] = 64'h3FF0000000000002; vb[4] = 64'h3FF0000000000001;
    va[5] = 64'h0000000000000005; vb[5] = 64'h0000000000000001;
    va[6] = 64'h4059000000000000; vb[6] = 64'h4024000000000000;
    va[7] = 64'h4340000000000000; vb[7] = 64'h3FF0000000000000;
    va[8] = 64'h0010000000000000; vb[8] = 64'h000FFFFFFFFFFFFF;
    va[9] = 64'h7FE0000000000000; vb[9] = 64'h7FD0000000000000;

    for (i = 0; i < 10; i = i + 1)
      swapchk(va[i], vb[i]);

    // 1.5 - 1.0 both orders: identical, nonzero magnitude
    run(64'h3FF8000000000000, 64'h3FF0000000000000, s1, d1, e1);
    run(64'h3FF0000000000000, 64'h3FF8000000000000, s2, d2, e2);
    if (d1 !== d2 || e1 !== e2)
      $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] 1.5/1.0 magnitude differs by order");

    // a == b
    eqchk(64'h3FF8000000000000);
    eqchk(64'h4059000000000000);
    eqchk(64'h0000000000000005);
    eqchk(64'h3FF0000000000000);

    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule
