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
      repeat (10) @(negedge clk);
    end
  endtask

  integer j;
  integer nz_count;
  reg [10:0] prev_exp;
  reg [10:0] base_exp;
  reg [51:0] fb;
  reg [51:0] mask;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    // warm-up vector after reset
    apply({1'b0, 11'h400, 52'h1}, {1'b0, 11'h400, 52'h0});

    // diff_zero: identical operands -> zero result
    apply({1'b0, 11'h400, 52'h123456789ab}, {1'b0, 11'h400, 52'h123456789ab});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero: %h", diff_2);

    // diff_msb_set: 2.0 - 1.0 = 1.0 (nonzero, normalized)
    apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, 52'd0});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (2.0-1.0) %h", diff_2);
    base_exp = exponent_2;

    // second-bit-set / progressive shifts: 2.0 - (2 - 2^-j) = 2^-j
    // each additional leading zero must lower exponent_2 by exactly one
    prev_exp = base_exp;
    for (j = 1; j <= 50; j = j + 1) begin
      mask = (52'd1 << (52 - j)) - 52'd1;
      fb = ~mask;
      apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, fb});
      if (diff_2[55] !== 1'b1)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] not normalized j=%0d diff=%h", j, diff_2);
      if (exponent_2 !== prev_exp - 11'd1)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent step j=%0d got %h prev %h", j, exponent_2, prev_exp);
      prev_exp = exponent_2;
    end

    // large exponent difference with full fraction: result normalized
    apply({1'b0, 11'h401, 52'hFFFFFFFFFFFFF}, {1'b0, 11'h400, 52'd0});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (large) %h", diff_2);

    apply({1'b0, 11'h402, 52'h8000000000000}, {1'b0, 11'h400, 52'h4000000000000});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (expdiff2) %h", diff_2);

    // equal exponents, single-bit differences (large normalization shifts):
    // whenever result is nonzero it must be normalized, exponent must step by one per bit
    nz_count = 0;
    prev_exp = 11'd0;
    for (j = 51; j >= 0; j = j - 1) begin
      apply({1'b0, 11'h400, 52'd1 << j}, {1'b0, 11'h400, 52'd0});
      if (diff_2 !== 56'd0) begin
        if (diff_2[55] !== 1'b1)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] equal-exp not normalized bit=%0d diff=%h", j, diff_2);
        if (nz_count > 0 && exponent_2 !== prev_exp - 11'd1)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] equal-exp exponent step bit=%0d got %h prev %h", j, exponent_2, prev_exp);
        prev_exp = exponent_2;
        nz_count = nz_count + 1;
      end
    end

    // diff_zero again after nonzero results
    apply({1'b0, 11'h3FF, 52'h5}, {1'b0, 11'h3FF, 52'h5});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero (2): %h", diff_2);

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule
