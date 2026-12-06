module tb_REQ_DENORMAL_DETECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  reg [55:0] ref_diff;
  reg [10:0] ref_exp;

  fpu_sub dut(clk, rst, enable, opa, opb, fpu_op, sign, diff_2, exponent_2);
  always #5 clk = ~clk;

  // Drive on negedge, let pipeline settle
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (8) @(negedge clk);
    end
  endtask

  task check_known(input [255:0] name);
    begin
      if ((^diff_2) === 1'bx || (^exponent_2) === 1'bx || sign === 1'bx)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: outputs unknown", name);
    end
  endtask

  task check_nonzero(input [255:0] name);
    begin
      check_known(name);
      if (diff_2 === 56'h0)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: diff unexpectedly zero", name);
    end
  endtask

  // Normalized result: MSB of diff_2 should be 1 unless exponent hit minimum
  task check_norm_or_min(input [255:0] name);
    begin
      check_nonzero(name);
      if (diff_2[55] !== 1'b1 && exponent_2 > 11'd1)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: not normalized (exp %0d)", name, exponent_2);
    end
  endtask

  task check_repeat(input [63:0] a, input [63:0] b, input [255:0] name);
    begin
      apply(a, b);
      ref_diff = diff_2; ref_exp = exponent_2;
      apply(a, b);
      if (diff_2 !== ref_diff || exponent_2 !== ref_exp)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: result not repeatable", name);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // small operand zero: x - 0 keeps x
    apply({1'b0, 11'd1030, 52'h5A5A5A}, 64'h0);
    check_norm_or_min("small zero");
    ref_diff = diff_2; ref_exp = exponent_2;
    apply({1'b0, 11'd1500, 52'h123456789ABC}, 64'h0);
    check_norm_or_min("small zero exp1500");
    if (exponent_2 === ref_exp)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small zero: exponent does not track input");
    if (exponent_2 < ref_exp)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small zero: larger input gave smaller exponent");

    // small nonzero by exponent
    apply({1'b0, 11'd1030, 52'h0}, {1'b0, 11'd1029, 52'h0});
    check_norm_or_min("small nonzero by exponent");
    apply({1'b0, 11'd1030, 52'h0}, {1'b0, 11'd1020, 52'h0});
    check_norm_or_min("small normal far");

    // large normal, small denormal
    apply({1'b0, 11'd3, 52'h0}, {1'b0, 11'd0, 52'h1});
    check_norm_or_min("large norm small denorm (exp3)");
    apply({1'b0, 11'd1, 52'h0}, {1'b0, 11'd0, 52'h1});
    check_nonzero("large norm small denorm (exp1)");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] norm/denorm exp1: exponent too large");
    apply({1'b0, 11'd1, 52'hFFFFF}, {1'b0, 11'd0, 52'hFFFFFFFFFFFFF});
    check_nonzero("norm-denorm with mantissa");

    // both denormal, small nonzero by mantissa
    apply({1'b0, 11'd0, 52'h10}, {1'b0, 11'd0, 52'h3});
    check_nonzero("both denormal");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both denormal: exponent too large");

    // large denormal, small zero
    apply({1'b0, 11'd0, 52'h10}, 64'h0);
    check_nonzero("large denormal small zero");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large denormal small zero: exponent too large");

    // swapped operand order
    apply({1'b0, 11'd0, 52'h3}, {1'b0, 11'd0, 52'h10});
    check_nonzero("swapped denormals");
    apply(64'h0, {1'b0, 11'd1030, 52'h5A5A5A});
    check_nonzero("swapped small zero");

    // equal denormals -> zero diff
    apply({1'b0, 11'd0, 52'h10}, {1'b0, 11'd0, 52'h10});
    if (diff_2 !== 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal operands: diff nonzero");

    // determinism
    check_repeat({1'b0, 11'd1, 52'h0}, {1'b0, 11'd0, 52'h1}, "repeat norm/denorm");
    check_repeat({1'b0, 11'd1030, 52'h77}, 64'h0, "repeat small zero");

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule
