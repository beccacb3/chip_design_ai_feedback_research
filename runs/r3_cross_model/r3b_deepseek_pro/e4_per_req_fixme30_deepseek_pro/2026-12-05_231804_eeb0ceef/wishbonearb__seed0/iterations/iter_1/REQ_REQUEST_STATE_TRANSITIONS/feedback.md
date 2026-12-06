### Requirement Group `[REQ_REQUEST_STATE_TRANSITIONS]`
Requirement: In each request state, if the corresponding master's request is asserted, the arbiter transitions to that master's grant state; otherwise, it moves to the next request state in round-robin order (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0).


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:59: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:91: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:95: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:96: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:99: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:100: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:108: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:113: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:114: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:122: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:133: warning: task definition for "test_req0_active_in_req0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:161: warning: task definition for "test_req0_inactive_in_req0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:193: warning: task definition for "test_req1_active_in_req1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:223: warning: task definition for "test_req1_inactive_in_req1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:256: warning: task definition for "test_req2_active_in_req2" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:287: warning: task definition for "test_req2_inactive_in_req2" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:322: warning: task definition for "test_all_masters_requesting" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:366: warning: task definition for "test_no_master_requesting" has an empty port declaration list!
