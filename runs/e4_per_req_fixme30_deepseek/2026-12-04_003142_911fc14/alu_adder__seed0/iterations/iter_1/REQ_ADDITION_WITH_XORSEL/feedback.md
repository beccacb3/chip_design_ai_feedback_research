### Requirement Group `[REQ_ADDITION_WITH_XORSEL]`
Requirement: Computes each bit of the sum output z as the XOR of the bitwise XOR of
the operands and the carry bit, conditionally gated by XORsel. When
XORsel is 1, the carry propagates into the sum; when XORsel is 0, the
sum is simply the bitwise XOR of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/alu_adder__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_WITH_XORSEL.sv:52: FAIL: [REQ_ADDITION_WITH_XORSEL] xorsel_enabled_with_orsel: carry_out mismatch. Expected 0, got 1fe
       Time: 22000 Scope: tb_REQ_ADDITION_WITH_XORSEL.check_outputs
