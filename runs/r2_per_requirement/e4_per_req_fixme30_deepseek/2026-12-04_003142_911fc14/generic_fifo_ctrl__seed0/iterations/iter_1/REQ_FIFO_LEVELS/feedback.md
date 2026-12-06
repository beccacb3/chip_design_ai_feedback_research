### Requirement Group `[REQ_FIFO_LEVELS]`
Requirement: The write clock domain FIFO level must be calculated as the difference between the write pointer
and the synchronized read pointer. This level is used for full and almost full status generation. The read clock domain FIFO level must be calculated as the difference between the synchronized
write pointer and the read pointer. This level is used for empty and almost empty status generation.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_level_zero...
Testing read_level_zero...
Testing write_level_nonzero...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:72: FAIL: [REQ_FIFO_LEVELS] write_level_nonzero: walmost_full mismatch. Expected 0, got 1
       Time: 335000 Scope: tb_REQ_FIFO_LEVELS.check_write_level
