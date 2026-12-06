### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:93: warning: task definition for "wait_wr_stable" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:98: warning: task definition for "wait_rd_stable" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:103: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:118: warning: task definition for "check_reset_state" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:134: warning: task definition for "fill_fifo" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:171: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:171: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:152: warning: task definition for "empty_fifo" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:177: warning: task definition for "test_write_only" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:224: warning: task definition for "test_read_only" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:312: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:312: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:268: warning: task definition for "test_both_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:339: warning: task definition for "test_both_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:393: warning: task definition for "test_flag_transitions" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:478: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:478: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:528: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:528: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:484: warning: task definition for "test_independent_clocks" has an empty port declaration list!
