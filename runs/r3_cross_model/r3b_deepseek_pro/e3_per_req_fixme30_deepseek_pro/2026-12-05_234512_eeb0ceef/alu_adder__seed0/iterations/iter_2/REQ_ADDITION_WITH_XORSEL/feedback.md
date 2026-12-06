### Requirement Group `[REQ_ADDITION_WITH_XORSEL]`
Requirement: Computes each bit of the sum output z as the XOR of the bitwise XOR of
the operands and the carry bit, conditionally gated by XORsel. When
XORsel is 1, the carry propagates into the sum; when XORsel is 0, the
sum is simply the bitwise XOR of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_ADDITION_WITH_XORSEL testbench
==============================================
Testing XORsel disabled (XORsel=0) with various ORsel and carry_in...
Testing XORsel disabled with carry_in=1 (carry should be ignored)...
Testing XORsel enabled (XORsel=1) with various ORsel and carry_in...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/alu_adder__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDITION_WITH_XORSEL.sv:122: FAIL: [REQ_ADDITION_WITH_XORSEL] z mismatch: x=170, y=85, carry_in=0, ORsel=1, XORsel=1, got=1, expected=255
       Time: 2015000 Scope: tb_REQ_ADDITION_WITH_XORSEL.test_single
