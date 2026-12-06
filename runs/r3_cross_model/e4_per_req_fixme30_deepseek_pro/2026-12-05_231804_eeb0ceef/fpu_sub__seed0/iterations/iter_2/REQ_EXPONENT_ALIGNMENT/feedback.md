### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_EXPONENT_ALIGNMENT tests...
==============================================
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_EXPONENT_ALIGNMENT.sv:102: FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario 'normal_exponent_difference_opa_gt_opb': exponent_2 mismatch. Expected 1025, got 0
       Time: 135000 Scope: tb_REQ_EXPONENT_ALIGNMENT.check_exponent
