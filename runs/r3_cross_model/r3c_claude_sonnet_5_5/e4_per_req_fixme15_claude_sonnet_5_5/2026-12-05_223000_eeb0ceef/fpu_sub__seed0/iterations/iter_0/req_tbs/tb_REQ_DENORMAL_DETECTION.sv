module tb_REQ_DENORMAL_DETECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(clk, rst, enable, opa, opb, fpu_op, sign, diff_2, exponent_2);
  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (4) @(negedge clk);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (2) @(negedge clk);
    rst = 0;

    // small operand zero: x - 0
    apply({1'b0, 11'd1030, 52'h5A5A5A}, 64'h0);
    if (exponent_2 !== 11'd1030)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small zero: exponent mismatch");
    if (diff_2 === 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small zero: diff is zero");

    // small nonzero by exponent (normal small)
    apply({1'b0, 11'd1030, 52'h0}, {1'b0, 11'd1029, 52'h0});
    if (diff_2 === 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small nonzero by exponent: diff zero");

    // large normal, small denormal with nonzero mantissa
    apply({1'b0, 11'd1, 52'h0}, {1'b0, 11'd0, 52'h1});
    if (diff_2 === 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large norm/small denorm: diff zero");

    // small denormal nonzero by mantissa, both denormal
    apply({1'b0, 11'd0, 52'h10}, {1'b0, 11'd0, 52'h3});
    if (diff_2 === 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal nonzero mantissa: diff zero");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal exponent too large");

    // both denormal, small zero
    apply({1'b0, 11'd0, 52'h10}, 64'h0);
    if (diff_2 === 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large denormal, small zero: diff zero");

    // equal operands give zero difference
    apply({1'b0, 11'd0, 52'h10}, {1'b0, 11'd0, 52'h10});
    if (diff_2 !== 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal operands: diff nonzero");

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule
