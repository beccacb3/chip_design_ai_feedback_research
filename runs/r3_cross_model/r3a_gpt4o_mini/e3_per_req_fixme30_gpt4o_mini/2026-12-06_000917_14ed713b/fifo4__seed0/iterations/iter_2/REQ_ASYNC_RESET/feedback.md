### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When the active-low reset (rst) is asserted, the FIFO must be cleared to its
default state. This includes resetting the write pointer (wp) to 0, the read
pointer (rp) to 0, and the gray bit (gb) to 0. This makes the FIFO empty and
ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_ASYNC_RESET.sv:42: FAIL: [REQ_ASYNC_RESET] Expected empty = 0, got empty = 1
       Time: 35000 Scope: tb_REQ_ASYNC_RESET.check_fifo_state
