### Requirement Group `[REQ_CLEAR_OPERATION]`
Requirement: When the clear input (clr) is asserted, the FIFO must be cleared to its
default state, similar to reset. This includes resetting the write pointer
(wp) to 0, the read pointer (rp) to 0, and the gray bit (gb) to 0. This
makes the FIFO empty and ready for new operations.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:37: warning: task definition for "reset_fifo" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:47: warning: task definition for "clear_fifo" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:68: warning: task definition for "read_fifo" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:97: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_CLEAR_OPERATION.sv:97: error: Syntax error in task arguments.
