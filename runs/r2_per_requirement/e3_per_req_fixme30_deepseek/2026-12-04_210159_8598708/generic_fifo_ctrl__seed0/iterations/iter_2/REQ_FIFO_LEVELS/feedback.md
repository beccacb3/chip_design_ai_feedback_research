### Requirement Group `[REQ_FIFO_LEVELS]`
Requirement: The write clock domain FIFO level must be calculated as the difference between the write pointer
and the synchronized read pointer. This level is used for full and almost full status generation. The read clock domain FIFO level must be calculated as the difference between the synchronized
write pointer and the read pointer. This level is used for empty and almost empty status generation.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: write_level_zero
Test 2: write_level_nonzero
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_LEVELS.sv:125: FAIL: [REQ_FIFO_LEVELS] write_level_nonzero: Expected not almost full, got almost full
       Time: 287000 Scope: tb_REQ_FIFO_LEVELS.check_write_level
