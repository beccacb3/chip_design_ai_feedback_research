### Requirement Group `[REQ_ADDITION_WITH_XORSEL]`
Requirement: Computes each bit of the sum output z as the XOR of the bitwise XOR of
the operands and the carry bit, conditionally gated by XORsel. When
XORsel is 1, the carry propagates into the sum; when XORsel is 0, the
sum is simply the bitwise XOR of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/alu_adder__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_WITH_XORSEL.sv:38: FAIL: [REQ_ADDITION_WITH_XORSEL] Unexpected z value: got 00010000, expected 00001110
       Time: 10000 Scope: tb_REQ_ADDITION_WITH_XORSEL.check_output
