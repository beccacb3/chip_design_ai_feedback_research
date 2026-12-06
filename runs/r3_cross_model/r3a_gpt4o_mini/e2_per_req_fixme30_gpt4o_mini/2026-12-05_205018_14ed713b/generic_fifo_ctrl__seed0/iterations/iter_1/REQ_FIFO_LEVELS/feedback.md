### Requirement Group `[REQ_FIFO_LEVELS]`
Requirement: The write clock domain FIFO level must be calculated as the difference between the write pointer
and the synchronized read pointer. This level is used for full and almost full status generation. The read clock domain FIFO level must be calculated as the difference between the synchronized
write pointer and the read pointer. This level is used for empty and almost empty status generation.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:93: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:107: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:128: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_LEVELS.sv:76: warning: task definition for "test_fifo_levels" has an empty port declaration list!
