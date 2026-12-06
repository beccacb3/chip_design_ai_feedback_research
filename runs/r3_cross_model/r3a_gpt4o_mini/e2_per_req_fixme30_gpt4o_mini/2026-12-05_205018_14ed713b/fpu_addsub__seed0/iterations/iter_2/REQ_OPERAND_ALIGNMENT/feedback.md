### Requirement Group `[REQ_OPERAND_ALIGNMENT]`
Requirement: When the enable signal is asserted, the module must align the mantissas of the two operands
by shifting the smaller operand's mantissa right by the exponent difference. The hidden bit
must be included for normalized numbers, and bits shifted out must be tracked for rounding.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:89: FAIL: [REQ_OPERAND_ALIGNMENT] Output mismatch for inputs 4000000000000000 and 3ff0000000000000. Expected: 7ff0000000000000, Got: 4008000000000000
       Time: 265000 Scope: tb_REQ_OPERAND_ALIGNMENT.test_operand_alignment
