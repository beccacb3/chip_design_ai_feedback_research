module tb_REQ_EXPONENT_ALIGNMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg [55:0] r_diff;
  reg [10:0] r_exp;
  reg [10:0] base_exp;
  reg [55:0] base_diff;
  integer d;
  reg [10:0] ea, eb;

  // Apply operands, hold stable, capture result after pipeline settles.
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (10) @(negedge clk);
      r_diff = diff_2; r_exp = exponent_2;
      if (^r_diff === 1'bx || ^r_exp === 1'bx)
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] X on outputs");
      if (r_diff == 56'h0)
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] zero difference for nonzero result");
    end
  endtask

  // Value must be n contiguous ones starting at its MSB, then zeros.
  function automatic bit ones_pattern(input [55:0] v, input integer n);
    integer i, m;
    bit ok;
    begin
      m = -1;
      for (i = 0; i < 56; i = i + 1) if (v[i]) m = i;
      ok = (m >= 0);
      for (i = 0; i < 56; i = i + 1) begin
        if (ok) begin
          if (i > m) begin if (v[i]) ok = 0; end
          else if (i > m - n) begin if (!v[i]) ok = 0; end
          else begin if (v[i]) ok = 0; end
        end
      end
      if (m + 1 < n) ok = 0;
      ones_pattern = ok;
    end
  endfunction

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // equal exponents: 1.5 - 1.0 = 0.5 (one significant bit)
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    if (!ones_pattern(r_diff, 1))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp: wrong mantissa");
    base_exp = r_exp; base_diff = r_diff;

    // swapped equal-exponent operands: same magnitude
    apply(64'h3FF0000000000000, 64'h3FF8000000000000);
    if (r_diff !== base_diff || r_exp !== base_exp)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp swap mismatch");

    // 2^k - 2^(k-1) with ea=0x3FF is the same value 0.5 -> same result
    apply({1'b0, 11'h3FF, 52'h0}, {1'b0, 11'h3FE, 52'h0});
    if (r_diff !== base_diff || r_exp !== base_exp)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] d=1 differs from equal-exp equivalent");

    // equal exponents at different scale: same mantissa, exponent shifted
    apply(64'h4008000000000000, 64'h4000000000000000); // 3.0-2.0 = 1.0
    if (r_exp !== base_exp + 11'd1 || !ones_pattern(r_diff, 1))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp scale mismatch");
    apply(64'h5008000000000000, 64'h5000000000000000);
    if (r_exp !== base_exp + 11'h101 || !ones_pattern(r_diff, 1))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp scale2 mismatch");

    // normal differences: 2^k - 2^(k-d) = d ones, exponent independent of d
    ea = 11'd1023 + 11'd10;
    for (d = 1; d <= 40; d = d + 3) begin
      eb = ea - d[10:0];
      apply({1'b0, ea, 52'h0}, {1'b0, eb, 52'h0});
      if (!ones_pattern(r_diff, d))
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] normal diff: wrong alignment (d=%0d)", d);
      if (d == 1) begin base_exp = r_exp; base_diff = r_diff; end
      if (r_exp !== base_exp)
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] normal diff: exponent changed (d=%0d)", d);
      if (d == 1 && base_exp !== (11'd1023 + 11'd10 - 11'd1) &&
          base_exp !== (11'd1023 + 11'd10))
        $display("NOTE: exponent encoding offset observed: %h", base_exp);
      // swapped operands: same magnitude
      apply({1'b0, eb, 52'h0}, {1'b0, ea, 52'h0});
      if (!ones_pattern(r_diff, d) || r_exp !== base_exp)
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] normal swap mismatch (d=%0d)", d);
    end

    // large normal (exp=1), small denormal: 2^-1022 - 0.5*2^-1022 = 0.5 -> 1 one
    apply(64'h0010000000000000, 64'h0008000000000000);
    if (!ones_pattern(r_diff, 1))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp1: wrong alignment");
    if (r_exp > 11'd1)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp1 exponent too large");

    // large exp=2, denormal small: effective diff 1 -> 2 - 0.5 = 1.5 -> "11"
    apply(64'h0020000000000000, 64'h0008000000000000);
    if (!ones_pattern(r_diff, 2))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp2: wrong alignment (missing -1 adjust)");
    if (r_exp > 11'd2)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp2 exponent too large");

    // large exp=3, denormal small: effective diff 2 -> 4 - 0.5 = 3.5 -> "111"
    apply(64'h0030000000000000, 64'h0008000000000000);
    if (!ones_pattern(r_diff, 3))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp3: wrong alignment");

    // swapped order of normal/denormal gives same magnitude
    apply(64'h0008000000000000, 64'h0030000000000000);
    if (!ones_pattern(r_diff, 3))
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm swap: wrong alignment");

    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule
