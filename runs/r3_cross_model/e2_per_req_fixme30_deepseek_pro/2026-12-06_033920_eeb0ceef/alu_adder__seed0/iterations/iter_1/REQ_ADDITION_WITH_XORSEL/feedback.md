### Requirement Group `[REQ_ADDITION_WITH_XORSEL]`
Requirement: Computes each bit of the sum output z as the XOR of the bitwise XOR of
the operands and the carry bit, conditionally gated by XORsel. When
XORsel is 1, the carry propagates into the sum; when XORsel is 0, the
sum is simply the bitwise XOR of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================================
Starting REQ_ADDITION_WITH_XORSEL tests
============================================================
--- Scenario: xorsel_disabled ---
--- Scenario: xorsel_enabled ---
--- Scenario: xorsel_disabled_with_carry ---
--- Scenario: xorsel_enabled_with_carry ---
--- Additional XORsel gating verification ---
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/alu_adder__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_WITH_XORSEL.sv:137: FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario 'gating_cin1_xorsel0': carry_out mismatch. Got 000, expected 1ff (x=a5, y=5a, cin=1, ORsel=0, XORsel=0)
       Time: 4185000 Scope: tb_REQ_ADDITION_WITH_XORSEL.run_test
