### Requirement Group `[REQ_CLEAR_OPERATION]`
Requirement: When the clear input (clr) is asserted, the FIFO must be cleared to its
default state, similar to reset. This includes resetting the write pointer
(wp) to 0, the read pointer (rp) to 0, and the gray bit (gb) to 0. This
makes the FIFO empty and ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: clear_asserted
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_CLEAR_OPERATION.sv:108: FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO should not be empty after write
       Time: 56000 Scope: tb_REQ_CLEAR_OPERATION.check_clear_operation
