module tb_REQ_SUBTRACTION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (4) @(negedge clk);
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;

    // equal operands: zero difference
    apply(64'h4008000000000000, 64'h4008000000000000);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff not zero");
    apply(64'h3FF0000000000000, 64'h3FF0000000000000);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] equal 1.0 diff not zero");

    // 1.5 - 1.0 = 0.5 (positive)
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    if (sign !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 1.5-1.0");
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.5-1.0 not normalized");
    if (diff_2[54:0] !== 55'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.5-1.0 mantissa bits wrong");
    if (exponent_2 !== 11'h3FE)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.5-1.0 exponent wrong");

    // 2.0 - 1.0 = 1.0 (different exponents)
    apply(64'h4000000000000000, 64'h3FF0000000000000);
    if (sign !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 2.0-1.0");
    if (diff_2[55] !== 1'b1 || diff_2[54:0] !== 55'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 2.0-1.0 diff wrong");
    if (exponent_2 !== 11'h3FF)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 2.0-1.0 exponent wrong");

    // 1.0 - 1.5 = -0.5 (swap, magnitude same)
    apply(64'h3FF0000000000000, 64'h3FF8000000000000);
    if (sign !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for 1.0-1.5");
    if (diff_2[55] !== 1'b1 || diff_2[54:0] !== 55'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.0-1.5 magnitude wrong");
    if (exponent_2 !== 11'h3FE)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.0-1.5 exponent wrong");

    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule
