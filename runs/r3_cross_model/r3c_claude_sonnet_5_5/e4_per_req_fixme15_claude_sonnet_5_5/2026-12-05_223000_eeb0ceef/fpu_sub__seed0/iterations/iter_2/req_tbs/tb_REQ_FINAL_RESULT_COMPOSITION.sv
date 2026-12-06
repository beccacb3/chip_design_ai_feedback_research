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
  reg [55:0] m_one;
  integer tmp_off;
  integer msbpos;
  integer i;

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

  // Position of highest set bit of diff_2 (-1 if zero)
  function integer top_bit(input [55:0] v);
    integer k;
    begin
      top_bit = -1;
      for (k = 0; k < 56; k = k + 1)
        if (v[k]) top_bit = k;
    end
  endfunction

  // Normal result: sign, no X, leading zero, consistent normalized MSB, exponent offset
  task check_normal(input [63:0] a, input [63:0] b, input integer te,
                    input exp_sign, input use_m1);
    begin
      apply(a, b);
      if (sign !== exp_sign)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] sign wrong");
      if ((^diff_2) === 1'bx || (^exponent_2) === 1'bx)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] X on outputs");
      if (diff_2[55] !== 1'b0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] leading zero missing");
      if (diff_2 === 56'd0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 zero for nonzero result");
      if (exponent_2 === 11'd0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 zero for normal result");
      tmp_off = exponent_2;
      tmp_off = tmp_off - (te + 1023);
      if (!offset_set) begin
        offset = tmp_off; offset_set = 1;
        if (offset < -2 || offset > 2)
          $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 offset implausible");
        msbpos = top_bit(diff_2);
        if (msbpos < 53)
          $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] normalized MSB too low");
      end else begin
        if (tmp_off !== offset)
          $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 not adjusted exponent for shift");
        if (top_bit(diff_2) !== msbpos)
          $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] result not normalized consistently");
      end
      if (use_m1 && diff_2 !== m_one)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 mantissa wrong");
    end
  endtask

  task check_denorm(input [63:0] a, input [63:0] b, input exp_sign);
    begin
      apply(a, b);
      if (exponent_2 !== 11'd0)
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent not zero for denormal output");
      if ((^diff_2) === 1'bx)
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
    offset = 0; offset_set = 0; m_one = 0; tmp_off = 0; msbpos = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // shift_equals_55: equal operands -> exponent 0, diff 0
    apply(64'h4000000000000000, 64'h4000000000000000);
    if (exponent_2 !== 11'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent not zero for shift 55");
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 not zero for equal operands");
    apply(64'h3FF8000000000000, 64'h3FF8000000000000);
    if (exponent_2 !== 11'd0 || diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] equal operands (1.5) not zero");

    // normal_output / shift_not_55: 2.0 - 1.0 = 1.0 (calibration)
    check_normal(64'h4000000000000000, 64'h3FF0000000000000, 0, 1'b0, 0);
    m_one = diff_2;

    // Exact powers of two share the mantissa of 1.0
    check_normal(64'h4008000000000000, 64'h3FF0000000000000, 1, 1'b0, 1);
    check_normal(64'h3FF8000000000000, 64'h3FF0000000000000, -1, 1'b0, 1);
    check_normal(64'h3FF0000000000000, 64'h3FF8000000000000, -1, 1'b1, 1);
    check_normal(64'h3FF0000000000001, 64'h3FF0000000000000, -52, 1'b0, 1);
    check_normal(64'h4020000000000000, 64'h401C000000000000, 0, 1'b0, 1);
    check_normal(64'h401C000000000000, 64'h4020000000000000, 0, 1'b1, 1);
    // 4.0 - 1.0 = 3.0 (mantissa 1.5): differs from 1.0
    check_normal(64'h4010000000000000, 64'h3FF0000000000000, 1, 1'b0, 0);
    if (diff_2 === m_one)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] mantissa 1.5 equals 1.0");
    if (diff_2 !== (m_one | (56'd1 << (msbpos-1))))
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] mantissa 1.5 wrong");

    // normalized_input_denormal_output
    check_denorm(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 1'b0);
    check_denorm(64'h000FFFFFFFFFFFFF, 64'h0010000000000000, 1'b1);
    check_denorm(64'h0000000000000003, 64'h0000000000000001, 1'b0);
    check_denorm(64'h0000000000000001, 64'h0000000000000003, 1'b1);

    // normal output after denormal
    check_normal(64'h4000000000000000, 64'h3FF0000000000000, 0, 1'b0, 1);

    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
    $finish;
  end
endmodule
