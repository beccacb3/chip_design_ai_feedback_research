### Requirement Group `[REQ_OPERAND_COMPARISON]`
Requirement: When enabled, the module compares the exponents and mantissas of the two
operands to determine their relative magnitudes. It sets flags indicating
whether exponent_a is greater than exponent_b, whether they are equal,
whether mantissa_a is greater than or equal to mantissa_b, and finally
whether operand a is greater than or equal to operand b considering both
exponent and mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:57: FAIL: [REQ_OPERAND_COMPARISON] diff_2 mismatch. opa=4000000000000000, opb=3ff0000000000000, expected=10000000000000, got=00000000000000
       Time: 70000 Scope: tb_REQ_OPERAND_COMPARISON.check_sub
