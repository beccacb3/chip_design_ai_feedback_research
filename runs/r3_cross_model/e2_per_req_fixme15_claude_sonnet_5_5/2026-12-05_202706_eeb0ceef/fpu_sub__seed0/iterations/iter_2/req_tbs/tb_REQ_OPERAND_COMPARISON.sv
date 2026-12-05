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

  reg        s1, s2;
  reg [55:0] d1, d2;
  reg [10:0] e1, e2;

  // Apply operands, let the pipeline settle, sample away from the clock edge
  task run(input [63:0] a, input [63:0] b);
    begin
      opa = a; opb = b;
      repeat (10) @(posedge clk);
      #1;
      if (^{sign, diff_2, exponent_2} === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs a=%h b=%h", a, b);
    end
  endtask

  // Unequal pair: swapping operands must give same magnitude and opposite sign
  task chk(input [63:0] a, input [63:0] b);
    begin
      run(a, b);
      s1 = sign; d1 = diff_2; e1 = exponent_2;
      run(b, a);
      s2 = sign; d2 = diff_2; e2 = exponent_2;
      if (d1 === 56'd0 || d2 === 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] zero diff for unequal operands a=%h b=%h", a, b);
      if (d1 !== d2)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] diff differs on swap a=%h b=%h %h vs %h", a, b, d1, d2);
      if (e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent differs on swap a=%h b=%h %h vs %h", a, b, e1, e2);
      if (s1 === s2)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] sign did not flip on swap a=%h b=%h", a, b);
    end
  endtask

  task chk_equal(input [63:0] a);
    begin
      run(a, a);
      if (diff_2 !== 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] equal operands diff nonzero a=%h", a);
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 3'b001;
    repeat (3) @(posedge clk);
    #1 rst = 0; enable = 1;
    repeat (2) @(posedge clk);
    #1;

    // exponent_a greater (and swapped = exponent_a less)
    chk(64'h4000000000000000, 64'h3FF0000000000000);
    chk(64'h4010000000000000, 64'h3FF8000000000000);
    // exponent greater, mantissa of the larger-exponent operand smaller
    chk(64'h4000000000000000, 64'h3FFFFFFFFFFFFFFF);
    chk(64'h4000000000000000, 64'h3FEFFFFFFFFFFFFF);
    // equal exponent, mantissa_a greater / less
    chk(64'h3FF8000000000000, 64'h3FF4000000000000);
    chk(64'h4008000000000001, 64'h4008000000000000);
    chk(64'h3FF0000000000001, 64'h3FF0000000000000);
    // equal exponent, equal mantissa
    chk_equal(64'h3FF8000000000000);
    chk_equal(64'h4008123456789ABC);
    chk_equal(64'h3FF0000000000000);

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    $finish;
  end
endmodule
