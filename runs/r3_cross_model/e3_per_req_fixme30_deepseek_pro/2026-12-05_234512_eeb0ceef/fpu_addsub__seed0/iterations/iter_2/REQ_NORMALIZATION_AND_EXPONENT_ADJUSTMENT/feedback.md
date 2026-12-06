### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: addition_result
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:85: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready signal
       Time: 1045000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.wait_ready
