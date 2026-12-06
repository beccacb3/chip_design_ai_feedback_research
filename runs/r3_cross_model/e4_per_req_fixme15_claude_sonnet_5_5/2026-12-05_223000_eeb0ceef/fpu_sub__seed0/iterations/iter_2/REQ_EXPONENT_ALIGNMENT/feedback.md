### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:65: FAIL: [REQ_EXPONENT_ALIGNMENT] value mismatch eq1 a=4068000000000000 b=4064000000000000 diff2=40000000000000 exp2=1030
       Time: 120000 Scope: tb_REQ_EXPONENT_ALIGNMENT.check
