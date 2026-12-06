### Requirement Group `[REQ_BRANCH_SKIP]`
Requirement: The core evaluates branch conditions and skip conditions. Branch conditions are based on the status flags. Skip conditions are based on the result of the operation (zero, non-zero, carry) or the branch condition. The skip flag rNSKP controls whether the next instruction is executed or skipped.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:67: warning: task definition for "run_tests" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:92: warning: task definition for "initialize_memory" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:109: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:109: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:101: warning: task definition for "test_skip_if_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:119: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:119: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:114: warning: task definition for "test_skip_if_not_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:129: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:129: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:124: warning: task definition for "test_skip_if_not_carry" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:139: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:139: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:134: warning: task definition for "test_skip_unconditional" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:149: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:149: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:144: warning: task definition for "test_skip_if_bcc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:159: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:159: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:154: warning: task definition for "test_bz_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:169: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:169: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:164: warning: task definition for "test_bnz_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:179: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:179: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:174: warning: task definition for "test_bc_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:189: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:189: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:184: warning: task definition for "test_bnc_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:199: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:199: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:194: warning: task definition for "test_bov_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:209: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:209: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:204: warning: task definition for "test_bnov_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:219: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:219: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:214: warning: task definition for "test_bn_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:229: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:229: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_BRANCH_SKIP.sv:224: warning: task definition for "test_bnn_condition" has an empty port declaration list!
