module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
  reg clk = 0;
  reg rst = 1;
  reg enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Apply operands, hold them stable long enough for all pipeline stages to settle
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
    end
  endtask

  // Equal exponents, mantissa bit p set in opa only:
  // diff = 1<<(p+2) (hidden bit at 54, two guard bits), so shift = 53-p
  task check_shift(input integer p, input [10:0] e);
    integer sh;
    reg [51:0] m;
    reg [55:0] exp_d;
    reg [10:0] exp_e;
    begin
      m = 52'd1 << p;
      apply({1'b0, e, m}, {1'b0, e, 52'd0});
      sh = 53 - p;
      exp_d = 56'd1 << 55;
      exp_e = e - sh;
      if (diff_2 !== exp_d)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2=%h expected %h for bit %0d", diff_2, exp_d, p);
      if (exponent_2 !== exp_e)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent %0d expected %0d for bit %0d",
               exponent_2, exp_e, p);
      if (sign !== 1'b0)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] sign not 0 for bit %0d", p);
    end
  endtask

  integer i;
  initial begin
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (4) @(negedge clk);
    // large shift (p=0 -> shift 53) through small shift (p=51 -> shift 2)
    for (i = 0; i <= 51; i = i + 1) check_shift(i, 11'd1000);
    // different exponent base (shift_2 / exponent adjust path)
    for (i = 0; i <= 51; i = i + 5) check_shift(i, 11'd200);

    // exponent differs by one, zero mantissas: diff = 1<<53, shift 2
    apply({1'b0, 11'd1000, 52'd0}, {1'b0, 11'd999, 52'd0});
    if (diff_2 !== (56'd1 << 55))
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exp-diff-1 diff_2=%h", diff_2);
    if (exponent_2 !== 11'd998)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exp-diff-1 exponent=%0d expected 998", exponent_2);

    // zero difference
    apply({1'b0, 11'd1000, 52'h123456789AB}, {1'b0, 11'd1000, 52'h123456789AB});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff gave nonzero diff_2");

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule
