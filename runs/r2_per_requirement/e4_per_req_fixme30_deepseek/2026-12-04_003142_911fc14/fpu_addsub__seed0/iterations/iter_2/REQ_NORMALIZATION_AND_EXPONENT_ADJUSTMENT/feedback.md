### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Expected: 3ff8000000000000
Actual:   4008000000000000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:111: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow_addition mismatch
       Time: 300000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.check_result
