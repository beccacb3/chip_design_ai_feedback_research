### Requirement Group `[REQ_OPERAND_COMPARISON]`
Requirement: When enabled, the module compares the exponents and mantissas of the two
operands to determine their relative magnitudes. It sets flags indicating
whether exponent_a is greater than exponent_b, whether they are equal,
whether mantissa_a is greater than or equal to mantissa_b, and finally
whether operand a is greater than or equal to operand b considering both
exponent and mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:35: FAIL: [REQ_OPERAND_COMPARISON] magnitude differs on swap a=4000000000000000 b=3ff0000000000000
       Time: 106000 Scope: tb_REQ_OPERAND_COMPARISON.chk_pair
