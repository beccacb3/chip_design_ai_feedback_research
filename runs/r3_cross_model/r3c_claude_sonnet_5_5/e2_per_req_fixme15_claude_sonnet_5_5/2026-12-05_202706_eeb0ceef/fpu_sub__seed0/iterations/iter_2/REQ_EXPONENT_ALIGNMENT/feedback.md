### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:42: FAIL: [REQ_EXPONENT_ALIGNMENT] normal1 diff got 50000000000000 exp a0000000000000
       Time: 190000 Scope: tb_REQ_EXPONENT_ALIGNMENT.run
