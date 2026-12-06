### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When the active-low reset (rst) is asserted, the FIFO must be cleared to its
default state. This includes resetting the write pointer (wp) to 0, the read
pointer (rp) to 0, and the gray bit (gb) to 0. This makes the FIFO empty and
ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: reset_asserted
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:74: FAIL: [REQ_ASYNC_RESET] After reset, write, and read, dout should be 8'hAA, got xx
       Time: 95000 Scope: tb_REQ_ASYNC_RESET.check_reset_state
