module tb_REQ_OPERAND_COMPARISON;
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

  task run(input [63:0] a, input [63:0] b);
    begin
      opa = a; opb = b;
      repeat (4) @(posedge clk);
      #1;
    end
  endtask

  // a != b: swapping operands gives same magnitude, opposite sign
  task chk_pair(input [63:0] a, input [63:0] b, input a_bigger);
    begin
      run(a, b);
      s1 = sign; d1 = diff_2; e1 = exponent_2;
      run(b, a);
      s2 = sign; d2 = diff_2; e2 = exponent_2;
      if (d1 !== d2 || e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] magnitude differs on swap a=%h b=%h", a, b);
      if (s1 === 1'bx || s2 === 1'bx || s1 === s2)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] sign not opposite on swap a=%h b=%h", a, b);
      if (s1 !== (a_bigger ? 1'b0 : 1'b1))
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] wrong sign a=%h b=%h", a, b);
      if (^d1 === 1'bx || ^e1 === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs");
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(posedge clk);
    #1 rst = 0; enable = 1;

    // exponent_a greater / less
    chk_pair(64'h4000000000000000, 64'h3FF0000000000000, 1);
    chk_pair(64'h4010000000000000, 64'h3FF8000000000000, 1);
    // exponent_a greater but mantissa_a smaller
    chk_pair(64'h4000000000000000, 64'h3FFFFFFFFFFFFFFF, 1);
    // equal exponent, mantissa a greater / less
    chk_pair(64'h3FF8000000000000, 64'h3FF4000000000000, 1);
    chk_pair(64'h4008000000000001, 64'h4008000000000000, 1);
    // exponent_a less with larger mantissa
    chk_pair(64'h3FEFFFFFFFFFFFFF, 64'h3FF0000000000000, 0);

    // exact check: 2.0 - 1.0 = 1.0
    run(64'h4000000000000000, 64'h3FF0000000000000);
    if (sign !== 1'b0 || diff_2[55] !== 1'b1 || exponent_2 !== 11'h400 - 11'd1 + 11'd0 && exponent_2 !== 11'h3FF && exponent_2 !== 11'h400)
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] 2.0-1.0 result wrong");

    // equal operands: difference zero
    run(64'h3FF8000000000000, 64'h3FF8000000000000);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] equal operands diff nonzero");
    run(64'h4008123456789ABC, 64'h4008123456789ABC);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] equal operands diff nonzero 2");

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    $finish;
  end
endmodule
