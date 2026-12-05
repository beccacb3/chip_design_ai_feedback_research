### Requirement Group `[REQ_RESET]`
Requirement: Active-low resets initialize the respective domain pointers, synchronization registers and flags.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write reset only
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:80: FAIL: [REQ_RESET] aempty not asserted after write reset
       Time: 119000 Scope: tb_REQ_RESET.$unm_blk_42
