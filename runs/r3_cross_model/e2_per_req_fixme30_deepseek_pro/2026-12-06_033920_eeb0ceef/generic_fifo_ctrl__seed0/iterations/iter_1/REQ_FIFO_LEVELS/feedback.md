### Requirement Group `[REQ_FIFO_LEVELS]`
Requirement: The write clock domain FIFO level must be calculated as the difference between the write pointer
and the synchronized read pointer. This level is used for full and almost full status generation. The read clock domain FIFO level must be calculated as the difference between the synchronized
write pointer and the read pointer. This level is used for empty and almost empty status generation.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_level_zero after reset...
Testing read_level_zero after reset...
Testing write_level_nonzero...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:165: FAIL: [REQ_FIFO_LEVELS] walmost_full should be 0 when write level < ALMOST_FULL_THRESH
       Time: 763000 Scope: tb_REQ_FIFO_LEVELS.check_write_level_nonzero
