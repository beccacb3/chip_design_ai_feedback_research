### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted and reset is not asserted, the module
decomposes the 64-bit input operands opa and opb into their sign, exponent,
and mantissa fields. The exponent fields (bits 62:52) are stored in
exponent_a and exponent_b, and the mantissa fields (bits 51:0) are stored
in mantissa_a and mantissa_b.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: enabled_operation
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:105: FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_2 is X/Z after enabled operation
       Time: 25000 Scope: tb_REQ_OPERAND_DECOMPOSITION.verify_decomposition_through_subtraction
