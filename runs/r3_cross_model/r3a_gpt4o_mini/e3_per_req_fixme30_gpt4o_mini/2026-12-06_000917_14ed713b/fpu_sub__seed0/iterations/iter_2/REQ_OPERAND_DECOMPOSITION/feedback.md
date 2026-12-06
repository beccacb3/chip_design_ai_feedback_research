### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted and reset is not asserted, the module
decomposes the 64-bit input operands opa and opb into their sign, exponent,
and mantissa fields. The exponent fields (bits 62:52) are stored in
exponent_a and exponent_b, and the mantissa fields (bits 51:0) are stored
in mantissa_a and mantissa_b.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:89: FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch
       Time: 40000 Scope: tb_REQ_OPERAND_DECOMPOSITION.enabled_with_nonzero_operands
