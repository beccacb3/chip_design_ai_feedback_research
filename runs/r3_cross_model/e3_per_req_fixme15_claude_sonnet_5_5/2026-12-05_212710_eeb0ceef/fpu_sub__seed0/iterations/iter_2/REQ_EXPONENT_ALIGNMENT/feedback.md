### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:31: FAIL: [REQ_EXPONENT_ALIGNMENT] zero difference for nonzero result
       Time: 250000 Scope: tb_REQ_EXPONENT_ALIGNMENT.apply
