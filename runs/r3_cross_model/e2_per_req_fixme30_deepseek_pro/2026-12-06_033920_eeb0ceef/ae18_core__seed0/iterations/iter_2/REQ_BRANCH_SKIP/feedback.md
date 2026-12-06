### Requirement Group `[REQ_BRANCH_SKIP]`
Requirement: The core evaluates branch conditions and skip conditions. Branch conditions are based on the status flags. Skip conditions are based on the result of the operation (zero, non-zero, carry) or the branch condition. The skip flag rNSKP controls whether the next instruction is executed or skipped.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:189: FAIL: [REQ_BRANCH_SKIP] Timeout waiting for bz_condition_true
       Time: 595000 Scope: tb_REQ_BRANCH_SKIP.test_branch_condition
