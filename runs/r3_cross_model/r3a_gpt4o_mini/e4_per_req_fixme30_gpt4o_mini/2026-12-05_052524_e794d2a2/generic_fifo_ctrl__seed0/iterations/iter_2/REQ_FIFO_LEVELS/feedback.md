### Requirement Group `[REQ_FIFO_LEVELS]`
Requirement: The write clock domain FIFO level must be calculated as the difference between the write pointer
and the synchronized read pointer. This level is used for full and almost full status generation. The read clock domain FIFO level must be calculated as the difference between the synchronized
write pointer and the read pointer. This level is used for empty and almost empty status generation.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_LEVELS.sv:125: FAIL: [REQ_FIFO_LEVELS] Expected read level to be non-zero, got 0
       Time: 170000 Scope: tb_REQ_FIFO_LEVELS.test_fifo_levels
