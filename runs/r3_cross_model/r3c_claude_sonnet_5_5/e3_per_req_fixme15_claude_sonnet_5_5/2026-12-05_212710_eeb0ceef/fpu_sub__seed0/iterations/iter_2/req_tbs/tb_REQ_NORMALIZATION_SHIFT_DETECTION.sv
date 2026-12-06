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

  reg [55:0] ref_d;
  integer base;
  integer i;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
    end
  endtask

  function onehot(input [55:0] v);
    begin
      onehot = (v != 56'd0) && ((v & (v - 56'd1)) == 56'd0);
    end
  endfunction

  // Equal exponents, mantissa bit p set in opa only; shift = (51-p) + const
  task check_shift(input integer p, input [10:0] e);
    reg [51:0] m;
    integer exp_e;
    begin
      m = 52'd1 << p;
      apply({1'b0, e, m}, {1'b0, e, 52'd0});
      exp_e = e - (51 - p) - base;
      if (!onehot(diff_2))
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2=%h not normalized one-hot for bit %0d", diff_2, p);
      if (diff_2 !== ref_d)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2=%h expected %h for bit %0d", diff_2, ref_d, p);
      if (exponent_2 !== exp_e[10:0])
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent %0d expected %0d for bit %0d",
               exponent_2, exp_e, p);
      if (sign !== 1'b0)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] sign not 0 for bit %0d", p);
    end
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (4) @(negedge clk);

    // Calibrate with smallest shift (diff_second_bit_set style / near MSB)
    apply({1'b0, 11'd1000, 52'h8000000000000}, {1'b0, 11'd1000, 52'd0});
    ref_d = diff_2;
    if (!onehot(ref_d))
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] calibration diff_2=%h not one-hot", ref_d);
    if (ref_d !== (56'd1 << 54))
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] normalized diff_2=%h expected bit 54", ref_d);
    base = 1000 - exponent_2;
    if (base < 0 || base > 4)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] calibration exponent offset %0d out of range", base);

    // Sweep from small shift to large normalization shift (p=0)
    for (i = 51; i >= 0; i = i - 1) check_shift(i, 11'd1000);
    for (i = 0; i <= 51; i = i + 5) check_shift(i, 11'd200);

    // Exponent differs by one, zero mantissas: diff = 0.5 * 2^1000 => exponent 999-base
    apply({1'b0, 11'd1000, 52'd0}, {1'b0, 11'd999, 52'd0});
    if (diff_2 !== ref_d)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exp-diff-1 diff_2=%h expected %h", diff_2, ref_d);
    if (exponent_2 !== (11'd999 - base[10:0]))
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exp-diff-1 exponent=%0d expected %0d",
             exponent_2, 999 - base);

    // Zero difference
    apply({1'b0, 11'd1000, 52'h123456789AB}, {1'b0, 11'd1000, 52'h123456789AB});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff gave nonzero diff_2=%h", diff_2);

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule
