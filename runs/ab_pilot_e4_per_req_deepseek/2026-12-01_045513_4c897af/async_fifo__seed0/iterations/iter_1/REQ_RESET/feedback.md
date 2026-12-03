### Requirement Group `[REQ_RESET]`
Requirement: Active-low resets initialize the respective domain pointers, synchronization registers and flags.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write reset...
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:83: FAIL: [REQ_RESET] write_reset: aempty not asserted after reset
       Time: 175000 Scope: tb_REQ_RESET.check_reset_state
