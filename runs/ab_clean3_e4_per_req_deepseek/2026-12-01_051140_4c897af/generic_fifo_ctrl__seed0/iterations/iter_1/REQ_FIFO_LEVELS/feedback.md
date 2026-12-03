### Requirement Group `[REQ_FIFO_LEVELS]`
Requirement: The write clock domain FIFO level must be calculated as the difference between the write pointer
and the synchronized read pointer. This level is used for full and almost full status generation. The read clock domain FIFO level must be calculated as the difference between the synchronized
write pointer and the read pointer. This level is used for empty and almost empty status generation.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_FIFO_LEVELS tests...
  write_level_zero: PASS
  write_level_nonzero: PASS
  read_level_zero: PASS
  read_level_nonzero: PASS
  write_level_full: PASS
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:157: FAIL: [REQ_FIFO_LEVELS] read_level_after_drain: Expected empty, got rempty=0
       Time: 666000 Scope: tb_REQ_FIFO_LEVELS.check_read_level
