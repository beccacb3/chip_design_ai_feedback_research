### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted and reset is not asserted, the module
decomposes the 64-bit input operands opa and opb into their sign, exponent,
and mantissa fields. The exponent fields (bits 62:52) are stored in
exponent_a and exponent_b, and the mantissa fields (bits 51:0) are stored
in mantissa_a and mantissa_b.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:91: FAIL: [REQ_OPERAND_DECOMPOSITION] enabled_operation: exponent_a mismatch. Expected 3ff, got xxx
       Time: 25000 Scope: tb_REQ_OPERAND_DECOMPOSITION.check_decomposition
