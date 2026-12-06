### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:69: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow: Expected 3ff8000000000000, got 4008000000000000
       Time: 350000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.check_result
