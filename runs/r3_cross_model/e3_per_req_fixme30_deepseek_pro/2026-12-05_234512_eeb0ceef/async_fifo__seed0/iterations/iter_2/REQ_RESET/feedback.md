### Requirement Group `[REQ_RESET]`
Requirement: Active-low resets initialize the respective domain pointers, synchronization registers and flags.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Initial: Reset both domains to establish clean state ===
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:151: FAIL: [REQ_RESET] After read reset (both domains reset), aempty should be 1, got 0
       Time: 200010 Scope: tb_REQ_RESET.check_read_reset_state
