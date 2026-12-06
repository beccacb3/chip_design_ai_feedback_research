### Requirement Group `[REQ_RESET]`
Requirement: Active-low resets initialize the respective domain pointers, synchronization registers and flags.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
TEST: REQ_RESET - Reset Verification
========================================
--- Scenario 1: Write reset only ---
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:199: FAIL: [REQ_RESET] Both released: aempty should be 1, got 0
       Time: 373352 Scope: tb_REQ_RESET.check_both_released_state
