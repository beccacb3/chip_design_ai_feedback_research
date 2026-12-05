### Requirement Group `[REQ_RESET]`
Requirement: Active-low resets initialize the respective domain pointers, synchronization registers and flags.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write reset only
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:66: FAIL: [REQ_RESET] write reset only - aempty not asserted
       Time: 120000 Scope: tb_REQ_RESET.check_reset_state
