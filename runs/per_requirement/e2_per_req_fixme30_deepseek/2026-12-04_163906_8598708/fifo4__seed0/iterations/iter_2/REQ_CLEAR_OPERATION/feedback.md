### Requirement Group `[REQ_CLEAR_OPERATION]`
Requirement: When the clear input (clr) is asserted, the FIFO must be cleared to its
default state, similar to reset. This includes resetting the write pointer
(wp) to 0, the read pointer (rp) to 0, and the gray bit (gb) to 0. This
makes the FIFO empty and ready for new operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing clear_asserted scenario
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:72: FAIL: [REQ_CLEAR_OPERATION] clear_asserted: data readback mismatch after clear (expected 0xA5, got 0x22)
       Time: 110000 Scope: tb_REQ_CLEAR_OPERATION.check_clear_state
