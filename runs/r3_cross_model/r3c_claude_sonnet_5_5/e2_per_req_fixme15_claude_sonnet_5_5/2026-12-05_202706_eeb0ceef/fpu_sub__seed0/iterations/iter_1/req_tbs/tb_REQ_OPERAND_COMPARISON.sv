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

  // Apply operands, hold long enough for the pipeline to settle, then sample
  task run(input [63:0] a, input [63:0] b);
    begin
      opa = a; opb = b;
      repeat (10) @(posedge clk);
      #1;
    end
  endtask

  // a_bigger: 1 -> |a|>|b| (sign 0), 0 -> |a|<|b| (sign 1)
  task chk(input [63:0] a, input [63:0] b, input a_bigger);
    begin
      run(a, b);
      if (^{sign, diff_2, exponent_2} === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs a=%h b=%h", a, b);
      if (sign !== (a_bigger ? 1'b0 : 1'b1))
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] wrong sign a=%h b=%h got %b", a, b, sign);
      if (diff_2 === 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] zero diff for unequal operands a=%h b=%h", a, b);
    end
  endtask

  task chk_equal(input [63:0] a);
    begin
      run(a, a);
      if (^{sign, diff_2, exponent_2} === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs equal a=%h", a);
      if (diff_2 !== 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] equal operands diff nonzero a=%h", a);
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(posedge clk);
    #1 rst = 0; enable = 1;
    repeat (2) @(posedge clk);
    #1;

    // exponent_a greater
    chk(64'h4000000000000000, 64'h3FF0000000000000, 1);
    chk(64'h4010000000000000, 64'h3FF8000000000000, 1);
    // exponent_a greater, mantissa_a smaller
    chk(64'h4000000000000000, 64'h3FFFFFFFFFFFFFFF, 1);
    // exponent_a less
    chk(64'h3FF0000000000000, 64'h4000000000000000, 0);
    chk(64'h3FF8000000000000, 64'h4010000000000000, 0);
    // exponent_a less, mantissa_a larger
    chk(64'h3FFFFFFFFFFFFFFF, 64'h4000000000000000, 0);
    // equal exponent, mantissa_a greater
    chk(64'h3FF8000000000000, 64'h3FF4000000000000, 1);
    chk(64'h4008000000000001, 64'h4008000000000000, 1);
    // equal exponent, mantissa_a less
    chk(64'h3FF4000000000000, 64'h3FF8000000000000, 0);
    chk(64'h4008000000000000, 64'h4008000000000001, 0);
    // equal exponent, mantissa equal
    chk_equal(64'h3FF8000000000000);
    chk_equal(64'h4008123456789ABC);

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    $finish;
  end
endmodule
