### Requirement Group `[REQ_ADDITION_WITH_XORSEL]`
Requirement: Computes each bit of the sum output z as the XOR of the bitwise XOR of
the operands and the carry bit, conditionally gated by XORsel. When
XORsel is 1, the carry propagates into the sum; when XORsel is 0, the
sum is simply the bitwise XOR of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/alu_adder__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_WITH_XORSEL.sv:125: FAIL: [REQ_ADDITION_WITH_XORSEL] orsel1_xorsel0_cin1: carry_out mismatch. Got 1fe, expected 1ff
       Time: 295000 Scope: tb_REQ_ADDITION_WITH_XORSEL.check_scenario
