`timescale 1ns/1ps

module tb_REQ_MANTISSA_ALIGNMENT;
  logic clk = 0, rst, enable;
  logic [63:0] opa, opb;
  logic [2:0] fpu_op;
  logic sign;
  logic [55:0] diff_2;
  logic [10:0] exponent_2;

  fpu_sub dut(.*);

  // Clock generation
  always #5 clk = ~clk;

  // Task to apply stimulus and check with proper timing
  task automatic check(input [63:0] a, b, input [2:0] op, input logic exp_sign,
                       input logic [55:0] exp_diff, input logic [10:0] exp_exp);
    begin
      // Apply stimulus at negedge
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      
      // Wait for 10 clock cycles to allow DUT pipeline to complete
      repeat (10) @(posedge clk);
      #1; // Small delay to avoid race conditions
      
      if (sign !== exp_sign || diff_2 !== exp_diff || exponent_2 !== exp_exp) begin
        $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Mismatch: opa=%h opb=%h op=%0d got sign=%b diff=%h exp=%h expected sign=%b diff=%h exp=%h",
               a, b, op, sign, diff_2, exponent_2, exp_sign, exp_diff, exp_exp);
      end
      
      // Deassert enable
      @(negedge clk);
      enable = 0;
    end
  endtask

  // Helper to build IEEE 754 double
  function automatic [63:0] make_double(input logic s, input [10:0] e, input [51:0] m);
    return {s, e, m};
  endfunction

  initial begin
    // Reset sequence
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    @(negedge clk);
    rst = 0;
    @(negedge clk);

    // Scenario: both_normalized - simple subtraction with equal exponents
    // 1.0 - 0.5 = 0.5
    // 1.0: sign=0 exp=1023 mant=0
    // 0.5: sign=0 exp=1022 mant=0
    // After alignment: minuend = {1, mant_a, 2'b00} = 56'h10000000000000
    // subtrahend shifted right by 1: 56'h08000000000000
    // diff = 56'h08000000000000, normalized shift = 1, exponent = 1022
    check(make_double(0, 1023, 0), make_double(0, 1022, 0), 3'b000, 0, 56'h08000000000000, 11'd1022);

    // Scenario: large_denormal - large operand normalized, small denormal
    // 1.0 - denormal(2^-1074) = 1.0 - tiny
    // denormal: exp=0 mant=1
    // exponent_diff = 1023 - 1 = 1022 (adjusted for denorm)
    // subtrahend shifted right by 1022, becomes 0
    // special fraction enable: subtrahend = 1
    // diff = 56'h0FFFFFFFFFFFFF (after subtract 1 from 1.0)
    check(make_double(0, 1023, 0), make_double(0, 0, 1), 3'b000, 0, 56'h0FFFFFFFFFFFFF, 11'd1022);

    // Scenario: small_denormal - small operand denormal, large normalized
    // denormal(2^-1074) - 1.0 = -1.0 (approximately)
    // a < b, so swap: minuend = 1.0, subtrahend = denormal
    // sign = 1
    check(make_double(0, 0, 1), make_double(0, 1023, 0), 3'b000, 1, 56'h0FFFFFFFFFFFFF, 11'd1022);

    // Scenario: shift_makes_subtrahend_zero - large exponent difference
    // 1.0 - 2^-100 = 1.0 (subtrahend becomes 0 after shift)
    // exponent_diff = 1023 - 923 = 100
    // subtrahend shifted right by 100, becomes 0
    // special fraction enable: subtrahend = 1
    // diff = 56'h0FFFFFFFFFFFFF
    check(make_double(0, 1023, 0), make_double(0, 923, 0), 3'b000, 0, 56'h0FFFFFFFFFFFFF, 11'd1022);

    // Scenario: shift_does_not_zero_subtrahend - small exponent difference
    // 1.0 - 0.75 = 0.25
    // 0.75: exp=1022 mant=0x8000000000000
    // exponent_diff = 1
    // subtrahend shifted right by 1: {1, 0x8000000000000, 2'b00} >> 1 = 56'h0C000000000000
    // minuend = 56'h10000000000000
    // diff = 56'h04000000000000, normalized shift = 2, exponent = 1021
    check(make_double(0, 1023, 0), make_double(0, 1022, 52'h8000000000000), 3'b000, 0, 56'h04000000000000, 11'd1021);

    // Additional edge: both denormal
    // denormal(2^-1074) - denormal(2^-1074) = 0
    check(make_double(0, 0, 1), make_double(0, 0, 1), 3'b000, 0, 56'h00000000000000, 11'd0);

    // Edge: equal operands
    // 1.0 - 1.0 = 0
    check(make_double(0, 1023, 0), make_double(0, 1023, 0), 3'b000, 0, 56'h00000000000000, 11'd0);

    // Edge: negative result
    // 0.5 - 1.0 = -0.5
    check(make_double(0, 1022, 0), make_double(0, 1023, 0), 3'b000, 1, 56'h08000000000000, 11'd1022);

    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    $finish;
  end

endmodule
