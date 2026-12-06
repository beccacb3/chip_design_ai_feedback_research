### Requirement Group `[REQ_EMPTY_FLAG]`
Requirement: The empty flag must be asserted when the write pointer equals the read
pointer and the gray bit is not set. This indicates that the FIFO is empty
and contains no data to read. The gray bit is cleared on read operations,
which can transition the FIFO to the empty state.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:35: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:47: warning: task definition for "apply_clear" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:69: warning: task definition for "read_data" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:148: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:148: error: malformed statement
