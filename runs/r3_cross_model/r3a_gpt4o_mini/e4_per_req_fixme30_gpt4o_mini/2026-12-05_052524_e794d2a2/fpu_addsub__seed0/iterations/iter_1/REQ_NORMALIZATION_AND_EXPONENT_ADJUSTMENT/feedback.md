### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:83: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for sum round overflow
       Time: 30000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.test_sum_round_overflow
