### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Testing REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT ===
  PASS: addition_result: 1.5 + 2.5 = 4.0
  PASS: subtraction_result: 5.0 - 3.0 = 2.0
  PASS: sum_round_overflow: 1.5 + 1.5 = 3.0 (mantissa overflow, exponent adjusted)
  PASS: no_sum_round_overflow: 1.0 + 0.5 = 1.5 (no mantissa overflow)
  PASS: diff_round_overflow: 1.0 - 0.75 = 0.25 (mantissa underflow, exponent adjusted)
  PASS: no_diff_round_overflow: 3.0 - 1.0 = 2.0 (no significant normalization)
  PASS: addition_result: large + tiny = large (exponent alignment)
  PASS: diff_round_overflow: very close numbers subtraction (normalization shift)
  PASS: addition_result: -3.5 + 1.5 = -2.0
  PASS: subtraction_result: -1.0 - (-3.0) = 2.0
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:116: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow: overflow to infinity: Expected 7ff0000000000000, got xxxxxxxxxxxxxxxx
       Time: 235000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.perform_op_and_check
