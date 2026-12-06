### Requirement Group `[REQ_SIMULTANEOUS_PUSH_POP]`
Requirement: When a push and pop occur simultaneously (a new request is buffered while an existing
buffered request is forwarded and accepted), the buffer used count remains unchanged
since one entry is added and one is removed.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:49: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:84: warning: task definition for "clear_req" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:93: warning: task definition for "assert_accepted" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:98: warning: task definition for "deassert_accepted" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:127: warning: task definition for "pop_output_entry" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:119: error: Cannot "return" from tasks.
1 error(s) during elaboration.
