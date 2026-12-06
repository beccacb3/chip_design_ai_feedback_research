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
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X/Z on outputs diff=%h exp=%h", diff_2, exponent_2);
    end
  endtask

  task check_norm(input [255:0] tag);
    begin
      if (diff_2[54] !== 1'b1 || diff_2[55] !== 1'b0)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] not normalized (%0s) diff=%h", tag, diff_2);
    end
  endtask

  integer j;
  integer nz_count;
  reg [10:0] prev_exp;
  reg [51:0] fb;
  reg [51:0] mask;
  reg [51:0] one52;

  initial begin
    one52 = 52'd1;
    repeat (3) @(negedge clk);
    rst = 0;
    apply({1'b0, 11'h400, 52'h1}, {1'b0, 11'h400, 52'h0});

    // diff_zero
    apply({1'b0, 11'h400, 52'h123456789ab}, {1'b0, 11'h400, 52'h123456789ab});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero: %h", diff_2);

    // diff_msb_set: 2.0 - 1.0
    apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, 52'd0});
    check_norm("2.0-1.0");
    prev_exp = exponent_2;

    // progressive shifts: 2.0 - (2 - 2^-j) = 2^-j
    for (j = 1; j <= 50; j = j + 1) begin
      mask = (one52 << (52 - j)) - 52'd1;
      fb = ~mask;
      apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, fb});
      check_norm("progressive");
      if (prev_exp > 11'd1 && exponent_2 !== prev_exp - 11'd1)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent step j=%0d got %h prev %h", j, exponent_2, prev_exp);
      prev_exp = exponent_2;
    end

    // large exponent difference cases
    apply({1'b0, 11'h401, 52'hFFFFFFFFFFFFF}, {1'b0, 11'h400, 52'd0});
    check_norm("large");
    apply({1'b0, 11'h402, 52'h8000000000000}, {1'b0, 11'h400, 52'h4000000000000});
    check_norm("expdiff2");

    // equal exponents, single-bit differences
    nz_count = 0;
    prev_exp = 11'd0;
    for (j = 51; j >= 0; j = j - 1) begin
      apply({1'b0, 11'h400, one52 << j}, {1'b0, 11'h400, 52'd0});
      if (diff_2 !== 56'd0) begin
        check_norm("equal-exp");
        if (nz_count > 0 && prev_exp > 11'd1 && exponent_2 !== prev_exp - 11'd1)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] equal-exp exponent step bit=%0d got %h prev %h", j, exponent_2, prev_exp);
        prev_exp = exponent_2;
        nz_count = nz_count + 1;
      end
    end

    // diff_zero again
    apply({1'b0, 11'h3FF, 52'h5}, {1'b0, 11'h3FF, 52'h5});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero (2): %h", diff_2);

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule
