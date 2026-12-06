### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:72: FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0x3FF for 1.5 - 0.5
       Time: 40000 Scope: tb_REQ_EXPONENT_ALIGNMENT.test_normal_exponent_difference
