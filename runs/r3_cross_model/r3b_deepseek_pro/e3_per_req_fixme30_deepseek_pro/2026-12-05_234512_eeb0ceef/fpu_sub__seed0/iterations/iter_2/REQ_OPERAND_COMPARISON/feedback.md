### Requirement Group `[REQ_OPERAND_COMPARISON]`
Requirement: When enabled, the module compares the exponents and mantissas of the two
operands to determine their relative magnitudes. It sets flags indicating
whether exponent_a is greater than exponent_b, whether they are equal,
whether mantissa_a is greater than or equal to mantissa_b, and finally
whether operand a is greater than or equal to operand b considering both
exponent and mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_OPERAND_COMPARISON tests...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:196: FAIL: [REQ_OPERAND_COMPARISON] exp_a_gt_exp_b_man_a_gt_man_b - Exponent mismatch. Expected 1023, got    0
       Time: 50000 Scope: tb_REQ_OPERAND_COMPARISON.test_case
