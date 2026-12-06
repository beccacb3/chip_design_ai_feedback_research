module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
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
      repeat (5) @(negedge clk);
    end
  endtask

  // equal exponent, fb=0 case: fa = 2^k, expect lz = 52-k
  task check_pow(input integer k);
    reg [55:0] exp_d;
    reg [10:0] exp_e;
    reg [51:0] fa;
    begin
      fa = 52'd1 << k;
      apply({1'b0, 11'h400, fa}, {1'b0, 11'h400, 52'd0});
      exp_d = 56'd1 << 55;
      exp_e = 11'h400 - (52 - k);
      // diff = (hidden1+fa - hidden1) << 3 = 2^(k+3), normalized to bit 55
      if (diff_2 !== exp_d)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2 mismatch k=%0d got %h", k, diff_2);
      if (exponent_2 !== exp_e)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent mismatch k=%0d got %h exp %h", k, exponent_2, exp_e);
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    // zero diff
    apply({1'b0, 11'h400, 52'h123456789ab}, {1'b0, 11'h400, 52'h123456789ab});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero: %h", diff_2);
    // shifts of all sizes
    for (i = 0; i < 52; i = i + 1) check_pow(i);
    // msb-set / second-bit-set style: exponent difference 1
    apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, 52'd0});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (expdiff1) %h", diff_2);
    apply({1'b0, 11'h401, 52'hFFFFFFFFFFFFF}, {1'b0, 11'h400, 52'd0});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (large) %h", diff_2);
    apply({1'b0, 11'h402, 52'h8000000000000}, {1'b0, 11'h400, 52'h4000000000000});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (expdiff2) %h", diff_2);
    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule
