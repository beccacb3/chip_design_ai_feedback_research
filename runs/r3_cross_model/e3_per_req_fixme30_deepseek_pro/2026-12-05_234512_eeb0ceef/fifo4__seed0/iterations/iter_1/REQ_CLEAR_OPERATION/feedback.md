### Requirement Group `[REQ_CLEAR_OPERATION]`
Requirement: When the clear input (clr) is asserted, the FIFO must be cleared to its
default state, similar to reset. This includes resetting the write pointer
(wp) to 0, the read pointer (rp) to 0, and the gray bit (gb) to 0. This
makes the FIFO empty and ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running scenario: clear_asserted
Running scenario: clear_asserted_with_we
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_CLEAR_OPERATION.sv:130: FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: during clr+we: empty flag mismatch. Expected 1, got 0
       Time: 105000 Scope: tb_REQ_CLEAR_OPERATION.check_state
