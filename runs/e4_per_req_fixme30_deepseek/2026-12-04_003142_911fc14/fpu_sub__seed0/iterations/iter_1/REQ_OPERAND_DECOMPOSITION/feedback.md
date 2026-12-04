### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted and reset is not asserted, the module
decomposes the 64-bit input operands opa and opb into their sign, exponent,
and mantissa fields. The exponent fields (bits 62:52) are stored in
exponent_a and exponent_b, and the mantissa fields (bits 51:0) are stored
in mantissa_a and mantissa_b.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing enabled_operation scenario...
Testing enabled_with_nonzero_operands scenario...
Testing enabled_with_denormal_operand scenario...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:106: FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario 2: Non-deterministic output
       Time: 86000 Scope: tb_REQ_OPERAND_DECOMPOSITION.check_decomposition
