module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer k, i;
  reg [10:0] E;
  reg [63:0] a_v, b_v;
  reg [55:0] ref_diff2;
  integer ref_exp;
  integer prev_shift;
  integer cur_shift, lz;
  reg [55:0] dtmp;
  reg [63:0] rnd;

  function integer lead_zeros(input [55:0] d);
    integer j;
    reg found;
    begin
      lead_zeros = 56;
      found = 0;
      for (j = 55; j >= 0; j = j - 1)
        if (!found && d[j]) begin
          lead_zeros = 55 - j;
          found = 1;
        end
    end
  endfunction

  task run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
    end
  endtask

  // Check diff_shift against an independent leading-zero count of diff
  task check_lz(input integer id);
    begin
      dtmp = dut.diff;
      if (^dtmp === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X on diff id=%0d", id);
      if (^dut.diff_shift === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X on diff_shift id=%0d", id);
      cur_shift = dut.diff_shift;
      if (dtmp != 56'd0) begin
        lz = lead_zeros(dtmp);
        if (cur_shift !== lz)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_shift=%0d expected=%0d diff=%h id=%0d",
                 cur_shift, lz, dtmp, id);
      end
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    E = 11'h400;

    // diff_zero: equal operands
    run({1'b0, E, 52'h0123456789ab}, {1'b0, E, 52'h0123456789ab});
    if (dut.diff !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff not zero for equal operands diff=%h", dut.diff);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2 not zero diff=%h", diff_2);
    check_lz(1);

    // msb / near-msb cases: large magnitude differences
    run({1'b0, E + 11'd1, 52'h0}, {1'b0, E, 52'h0});
    check_lz(2);
    run({1'b0, E, 52'h0}, {1'b0, E - 11'd60, 52'h0});
    check_lz(3);
    run({1'b0, E, 52'hFFFFFFFFFFFFF}, {1'b0, E, 52'h0});
    check_lz(4);
    run({1'b0, E, 52'h0}, {1'b0, E - 11'd1, 52'h0});
    check_lz(5);

    // single-bit mantissa differences: shift grows by 1 per bit
    prev_shift = 0;
    for (k = 51; k >= 0; k = k - 1) begin
      a_v = {1'b0, E, 52'h0} | (64'd1 << k);
      b_v = {1'b0, E, 52'h0};
      run(a_v, b_v);
      check_lz(100 + k);
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X on outputs k=%0d", k);
      if (k == 51) begin
        ref_diff2 = diff_2;
        ref_exp = exponent_2;
        if (diff_2 == 56'd0)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] reference diff_2 zero");
      end else begin
        if (cur_shift !== prev_shift + 1)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] shift step k=%0d got=%0d prev=%0d",
                 k, cur_shift, prev_shift);
        if (diff_2 !== ref_diff2)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] normalized diff_2 mismatch k=%0d got=%h exp=%h",
                 k, diff_2, ref_diff2);
        if (exponent_2 !== ref_exp - (51 - k))
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent k=%0d got=%0d exp=%0d",
                 k, exponent_2, ref_exp - (51 - k));
      end
      prev_shift = cur_shift;
    end

    // reversed operand order
    for (k = 51; k >= 0; k = k - 5) begin
      a_v = {1'b0, E, 52'h0};
      b_v = {1'b0, E, 52'h0} | (64'd1 << k);
      run(a_v, b_v);
      check_lz(200 + k);
      if (diff_2 !== ref_diff2)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] reversed diff_2 mismatch k=%0d got=%h", k, diff_2);
      if (exponent_2 !== ref_exp - (51 - k))
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] reversed exponent k=%0d got=%0d", k, exponent_2);
    end

    // random operands: diff_shift must match leading-zero count
    for (i = 0; i < 40; i = i + 1) begin
      rnd = {$random, $random};
      a_v = {1'b0, E, rnd[51:0]};
      rnd = {$random, $random};
      b_v = {1'b0, E - rnd[2:0], rnd[51:0]};
      run(a_v, b_v);
      check_lz(300 + i);
    end

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule
