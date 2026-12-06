### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When the active-low reset (rst) is asserted, the FIFO must be cleared to its
default state. This includes resetting the write pointer (wp) to 0, the read
pointer (rp) to 0, and the gray bit (gb) to 0. This makes the FIFO empty and
ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: reset_asserted
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:113: FAIL: [REQ_ASYNC_RESET] reset_asserted - FIFO should be full before reset
       Time: 56000 Scope: tb_REQ_ASYNC_RESET
