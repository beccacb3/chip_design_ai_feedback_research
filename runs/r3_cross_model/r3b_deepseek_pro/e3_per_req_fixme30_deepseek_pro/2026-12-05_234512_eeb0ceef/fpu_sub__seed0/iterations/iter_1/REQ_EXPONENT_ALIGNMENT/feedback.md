### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== REQ_EXPONENT_ALIGNMENT Tests ===
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:152: FAIL: [REQ_EXPONENT_ALIGNMENT] Test 1: exponent_2 mismatch. Expected 1024, got 0
       Time: 60000 Scope: tb_REQ_EXPONENT_ALIGNMENT.check_exponent_alignment
