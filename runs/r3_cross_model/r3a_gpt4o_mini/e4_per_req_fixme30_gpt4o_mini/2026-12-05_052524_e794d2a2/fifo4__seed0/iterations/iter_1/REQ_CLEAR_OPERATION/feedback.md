### Requirement Group `[REQ_CLEAR_OPERATION]`
Requirement: When the clear input (clr) is asserted, the FIFO must be cleared to its
default state, similar to reset. This includes resetting the write pointer
(wp) to 0, the read pointer (rp) to 0, and the gray bit (gb) to 0. This
makes the FIFO empty and ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_CLEAR_OPERATION.sv:100: FAIL: [REQ_CLEAR_OPERATION] FIFO should be full after 4 writes.
       Time: 100000 Scope: tb_REQ_CLEAR_OPERATION
