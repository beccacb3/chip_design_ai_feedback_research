### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:60: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:121: warning: task definition for "test_write_only" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:183: warning: task definition for "test_read_only" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:228: warning: task definition for "test_both_enabled" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:344: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:344: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:311: warning: task definition for "test_both_disabled" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:358: warning: task definition for "test_independent_clocks" has an empty port declaration list!
