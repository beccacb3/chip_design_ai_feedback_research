### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When the active-low reset (rst) is asserted, the FIFO must be cleared to its
default state. This includes resetting the write pointer (wp) to 0, the read
pointer (rp) to 0, and the gray bit (gb) to 0. This makes the FIFO empty and
ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:48: FAIL: [REQ_ASYNC_RESET] reset_asserted - dout should be 0 after reset, got aa
       Time: 67000 Scope: tb_REQ_ASYNC_RESET.check_reset_state
