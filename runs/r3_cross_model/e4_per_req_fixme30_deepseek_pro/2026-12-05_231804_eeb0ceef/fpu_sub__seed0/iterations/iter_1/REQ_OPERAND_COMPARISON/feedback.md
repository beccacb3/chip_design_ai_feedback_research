### Requirement Group `[REQ_OPERAND_COMPARISON]`
Requirement: When enabled, the module compares the exponents and mantissas of the two
operands to determine their relative magnitudes. It sets flags indicating
whether exponent_a is greater than exponent_b, whether they are equal,
whether mantissa_a is greater than or equal to mantissa_b, and finally
whether operand a is greater than or equal to operand b considering both
exponent and mantissa.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: Scenario exponent_a_greater
PASS: Scenario exponent_a_equal_mantissa_a_greater
PASS: Scenario exponent_a_equal_mantissa_a_equal
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:119: FAIL: [REQ_OPERAND_COMPARISON] Scenario exponent_a_equal_mantissa_a_less: sign mismatch. Expected 1, got 0. opa=4000000000000000, opb=4008000000000000
       Time: 100000 Scope: tb_REQ_OPERAND_COMPARISON.test_comparison
