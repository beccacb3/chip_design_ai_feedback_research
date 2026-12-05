`timescale 1ns/1ps
module tb_REQ_FINAL_RESULT_COMPOSITION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  integer offset;
  reg offset_set;
  reg [55:0] m_one, m_prev;
  integer tmp_off;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (10) @(negedge clk);
      #1;
    end
  endtask

  // Normal (non-zero exponent) result check. te = true unbiased exponent of result.
  task check_normal(input [63:0] a, input [63:0] b, input integer te,
                    input exp_sign, input [55:0] expected_diff_or_x, input use_diff);
    begin
      apply(a, b);
      if (sign !== exp_sign)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] sign wrong");
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] X on outputs");
      if (diff_2[55] !== 1'b0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] leading zero missing");
      if (diff_2[54] !== 1'b1)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] normalized MSB missing");
      tmp_off = exponent_2;
      tmp_off = tmp_off - (te + 1023);
      if (!offset_set) begin
        offset = tmp_off; offset_set = 1;
        if (offset < -2 || offset > 2)
          $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 offset implausible");
      end else if (tmp_off !== offset)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 not adjusted exponent for shift");
      if (use_diff && diff_2 !== expected_diff_or_x)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 mantissa wrong");
    end
  endtask

  // Denormal output: exponent zero, non-zero mantissa, leading zero
  task check_denorm(input [63:0] a, input [63:0] b, input exp_sign);
    begin
      apply(a, b);
      if (exponent_2 !== 11'd0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent not zero for denormal output");
      if (^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] X on denormal diff_2");
      if (diff_2 === 56'd0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal diff_2 is zero");
      if (diff_2[55] !== 1'b0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal leading zero missing");
      if (sign !== exp_sign)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal sign wrong");
    end
  endtask

  initial begin
    offset = 0; offset_set = 0; m_one = 0; m_prev = 0; tmp_off = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // shift_equals_55_output: equal operands -> zero result
    apply(64'h4000000000000000, 64'h4000000000000000);
    if (exponent_2 !== 11'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent not zero for shift 55");
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 not zero for equal operands");
    apply(64'h3FF8000000000000, 64'h3FF8000000000000);
    if (exponent_2 !== 11'd0 || diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] equal operands (1.5) not zero");

    // normal_output / shift_not_55: 2.0 - 1.0 = 1.0 (calibrates offset, mantissa 1.0)
    check_normal(64'h4000000000000000, 64'h3FF0000000000000, 0, 1'b0, 56'd0, 0);
    m_one = diff_2;

    // 3.0 - 1.0 = 2.0 (same mantissa as 1.0)
    check_normal(64'h4008000000000000, 64'h3FF0000000000000, 1, 1'b0, m_one, 1);
    // 1.5 - 1.0 = 0.5
    check_normal(64'h3FF8000000000000, 64'h3FF0000000000000, -1, 1'b0, m_one, 1);
    // 1.0 - 1.5 = -0.5 (swapped, sign set)
    check_normal(64'h3FF0000000000000, 64'h3FF8000000000000, -1, 1'b1, m_one, 1);
    // 4.0 - 1.0 = 3.0 (mantissa 1.5)
    check_normal(64'h4010000000000000, 64'h3FF0000000000000, 1, 1'b0, m_one | (56'd1 << 53), 1);
    // (1+2^-52) - 1 = 2^-52 (large shift, not 55)
    check_normal(64'h3FF0000000000001, 64'h3FF0000000000000, -52, 1'b0, m_one, 1);
    // 8.0 - 7.0 = 1.0, exponent difference 0 vs 1 mix
    check_normal(64'h4020000000000000, 64'h401C000000000000, 0, 1'b0, m_one, 1);
    // 7.0 - 8.0 = -1.0
    check_normal(64'h401C000000000000, 64'h4020000000000000, 0, 1'b1, m_one, 1);

    // normalized_input_denormal_output: min normal - largest denormal = 2^-1074
    check_denorm(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 1'b0);
    check_denorm(64'h000FFFFFFFFFFFFF, 64'h0010000000000000, 1'b1);
    // denormal inputs
    check_denorm(64'h0000000000000003, 64'h0000000000000001, 1'b0);
    check_denorm(64'h0000000000000001, 64'h0000000000000003, 1'b1);

    // normal output again after denormal (state not stuck)
    check_normal(64'h4000000000000000, 64'h3FF0000000000000, 0, 1'b0, m_one, 1);

    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
    $finish;
  end
endmodule
