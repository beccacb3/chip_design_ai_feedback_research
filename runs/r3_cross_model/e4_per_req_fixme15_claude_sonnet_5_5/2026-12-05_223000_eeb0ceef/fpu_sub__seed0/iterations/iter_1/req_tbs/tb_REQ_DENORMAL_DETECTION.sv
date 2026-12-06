module tb_REQ_DENORMAL_DETECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  integer K;     // calibrated: exponent_2 + leading-one position for x-0 (normal x)
  integer p, v;

  fpu_sub dut(clk, rst, enable, opa, opb, fpu_op, sign, diff_2, exponent_2);
  always #5 clk = ~clk;

  function integer lead(input [55:0] d);
    integer i;
    begin
      lead = -1;
      for (i = 0; i < 56; i = i + 1)
        if (d[i]) lead = i;
    end
  endfunction

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (8) @(negedge clk);  // let pipeline settle
    end
  endtask

  // check normalized value invariant: exponent_2 + lead == K + delta
  task check_inv(input integer delta, input [255:0] name);
    begin
      p = lead(diff_2);
      if (p < 0)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: diff is zero", name);
      v = exponent_2;
      v = v + p;
      if (v !== K + delta)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: value/exponent mismatch (got %0d exp %0d)", name, v, K + delta);
    end
  endtask

  task check_nonzero(input [255:0] name);
    begin
      if (diff_2 === 56'h0 || ^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s: diff zero/unknown", name);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // small operand zero (exp=0, man=0): x - 0, result equals x
    apply({1'b0, 11'd1030, 52'h5A5A5A}, 64'h0);
    check_nonzero("small zero");
    if (^exponent_2 === 1'bx)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small zero: exponent unknown");
    K = lead(diff_2) + exponent_2;
    // x - 0 must keep x's mantissa pattern: top bits of diff_2 below leading one
    if (lead(diff_2) < 52)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small zero: mantissa truncated");

    // repeat with different exponent: small zero, exponent tracks input
    apply({1'b0, 11'd1500, 52'h123456789}, 64'h0);
    check_inv(1500 - 1030, "small zero exp 1500");

    // small nonzero by exponent (normal small): 2^7 - 2^6 = 2^6
    apply({1'b0, 11'd1030, 52'h0}, {1'b0, 11'd1029, 52'h0});
    check_inv(-1, "small nonzero by exponent");

    // small nonzero by exponent, small mantissa also set
    apply({1'b0, 11'd1030, 52'h0}, {1'b0, 11'd1020, 52'h0});
    check_nonzero("small normal far");

    // large normal, small denormal (nonzero mantissa): 2^3 - tiny
    apply({1'b0, 11'd3, 52'h0}, {1'b0, 11'd0, 52'h1});
    check_inv(2 - 1030, "large norm small denorm (exp3)");

    // large normal exp1, small denormal: result is just below 2^(1-1023)
    apply({1'b0, 11'd1, 52'h0}, {1'b0, 11'd0, 52'h1});
    check_nonzero("large norm small denorm (exp1)");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large norm small denorm: exponent too large");

    // large normal with mantissa, small denormal nonzero mantissa
    apply({1'b0, 11'd1, 52'hFFFFF}, {1'b0, 11'd0, 52'hFFFFFFFFFFFFF});
    check_nonzero("norm-denorm with mantissa");

    // both denormal: small nonzero by mantissa
    apply({1'b0, 11'd0, 52'h10}, {1'b0, 11'd0, 52'h3});
    check_nonzero("both denormal, small nonzero mantissa");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal exponent too large");

    // large denormal, small zero
    apply({1'b0, 11'd0, 52'h10}, 64'h0);
    check_nonzero("large denormal small zero");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large denormal small zero: exponent too large");

    // swapped order: opa smaller denormal, opb larger denormal
    apply({1'b0, 11'd0, 52'h3}, {1'b0, 11'd0, 52'h10});
    check_nonzero("swapped denormals");

    // swapped: opa zero, opb normal (small is opa)
    apply(64'h0, {1'b0, 11'd1030, 52'h5A5A5A});
    check_nonzero("swapped small zero");

    // equal denormal operands give zero difference
    apply({1'b0, 11'd0, 52'h10}, {1'b0, 11'd0, 52'h10});
    if (diff_2 !== 56'h0)
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal operands: diff nonzero");

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule
