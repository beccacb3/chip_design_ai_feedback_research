### Requirement Group `[REQ_CLEAR_OPERATION]`
Requirement: When the clear input (clr) is asserted, the FIFO must be cleared to its
default state, similar to reset. This includes resetting the write pointer
(wp) to 0, the read pointer (rp) to 0, and the gray bit (gb) to 0. This
makes the FIFO empty and ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
--- Test: clear_asserted ---
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:172: FAIL: clear_asserted_empty - unexpected data after post-clear write/read: xx
       Time: 100000 Scope: tb_REQ_CLEAR_OPERATION.verify_clear_effect
