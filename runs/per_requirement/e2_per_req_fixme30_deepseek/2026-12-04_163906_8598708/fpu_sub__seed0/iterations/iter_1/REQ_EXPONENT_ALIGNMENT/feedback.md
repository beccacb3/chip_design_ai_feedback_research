### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: normal_exponent_difference
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:108: FAIL: [REQ_EXPONENT_ALIGNMENT] normal_exponent_difference: Expected exponent difference 5, got 11
       Time: 46000 Scope: tb_REQ_EXPONENT_ALIGNMENT.check_exponent_alignment
