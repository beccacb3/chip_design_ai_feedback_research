### Requirement Group `[REQ_OPERAND_ALIGNMENT]`
Requirement: When the enable signal is asserted, the module must align the mantissas of the two operands
by shifting the smaller operand's mantissa right by the exponent difference. The hidden bit
must be included for normalized numbers, and bits shifted out must be tracked for rounding.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:95: FAIL: [REQ_OPERAND_ALIGNMENT] alignment_shift test failed: expected 0x3FF8000000000000, got 0x4004000000000000
       Time: 320000 Scope: tb_REQ_OPERAND_ALIGNMENT.test_alignment_shift
