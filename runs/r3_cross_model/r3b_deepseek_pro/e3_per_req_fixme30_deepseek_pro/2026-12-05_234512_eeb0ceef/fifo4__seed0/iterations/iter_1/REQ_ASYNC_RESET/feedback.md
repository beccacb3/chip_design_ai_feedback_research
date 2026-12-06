### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When the active-low reset (rst) is asserted, the FIFO must be cleared to its
default state. This includes resetting the write pointer (wp) to 0, the read
pointer (rp) to 0, and the gray bit (gb) to 0. This makes the FIFO empty and
ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running scenario: reset_asserted
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:214: FAIL: [REQ_ASYNC_RESET] reset_asserted: FIFO should not be empty before reset
       Time: 36000 Scope: tb_REQ_ASYNC_RESET
