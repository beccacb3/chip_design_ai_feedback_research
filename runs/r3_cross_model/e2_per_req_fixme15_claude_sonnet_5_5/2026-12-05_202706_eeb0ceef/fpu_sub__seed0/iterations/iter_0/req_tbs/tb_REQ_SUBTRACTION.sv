module tb_REQ_SUBTRACTION;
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

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (6) @(negedge clk);
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 3'b001;
    repeat (3) @(negedge clk);
    rst = 0;

    // Equal operands: zero difference
    apply(64'h4008000000000000, 64'h4008000000000000);
    if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff nonzero");
    apply(64'h3FF0000000000000, 64'h3FF0000000000000);
    if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal 1.0 diff nonzero");

    // Positive result, same exponent: 1.75 - 1.25 = 0.5
    apply(64'h3FFC000000000000, 64'h3FF4000000000000);
    if (^diff_2 === 1'bx) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on diff");
    if (diff_2 === 56'd0) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for unequal");
    if (diff_2[55] !== 1'b1) $fatal(1, "FAIL: [REQ_SUBTRACTION] not normalized");
    if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0");
    if (exponent_2 !== 11'h3FE) $fatal(1, "FAIL: [REQ_SUBTRACTION] exponent mismatch");

    // Positive result, different exponents: 4.0 - 1.0 = 3.0
    apply(64'h4010000000000000, 64'h3FF0000000000000);
    if (diff_2 === 56'd0 || diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] bad diff for 4-1");
    if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign for 4-1");
    if (exponent_2 !== 11'h400) $fatal(1, "FAIL: [REQ_SUBTRACTION] exponent for 4-1");

    // Negative result: 1.25 - 1.75
    apply(64'h3FF4000000000000, 64'h3FFC000000000000);
    if (sign !== 1'b1) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1");
    if (diff_2 === 56'd0 || diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] bad diff for negative result");

    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule
