### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Testing REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT ===
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:152: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result: 1.5 + 2.5 = 4.0: Expected 4010000000000000, got xxxxxxxxxxxxxxxx
       Time: 35000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.perform_op_and_check_exact
