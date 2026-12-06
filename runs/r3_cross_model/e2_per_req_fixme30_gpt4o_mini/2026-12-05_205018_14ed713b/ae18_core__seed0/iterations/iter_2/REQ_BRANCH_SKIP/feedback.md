### Requirement Group `[REQ_BRANCH_SKIP]`
Requirement: The core evaluates branch conditions and skip conditions. Branch conditions are based on the status flags. Skip conditions are based on the result of the operation (zero, non-zero, carry) or the branch condition. The skip flag rNSKP controls whether the next instruction is executed or skipped.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:67: warning: task definition for "run_tests" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:110: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:110: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:102: warning: task definition for "test_skip_if_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:122: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:122: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:115: warning: task definition for "test_skip_if_not_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:133: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:133: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:127: warning: task definition for "test_skip_if_not_carry" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:143: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:143: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:138: warning: task definition for "test_skip_unconditional" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:153: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:153: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:148: warning: task definition for "test_skip_if_bcc" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:163: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:163: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:158: warning: task definition for "test_bz_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:173: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:173: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:168: warning: task definition for "test_bz_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:183: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:183: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:178: warning: task definition for "test_bnz_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:193: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:193: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:188: warning: task definition for "test_bnz_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:203: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:203: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:198: warning: task definition for "test_bc_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:213: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:213: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:208: warning: task definition for "test_bc_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:223: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:223: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:218: warning: task definition for "test_bnc_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:233: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:233: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:228: warning: task definition for "test_bnc_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:243: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:243: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:238: warning: task definition for "test_bov_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:253: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:253: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:248: warning: task definition for "test_bov_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:263: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:263: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:258: warning: task definition for "test_bnov_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:273: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:273: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:268: warning: task definition for "test_bnov_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:283: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:283: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:278: warning: task definition for "test_bn_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:293: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:293: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:288: warning: task definition for "test_bn_condition_false" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:303: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:303: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:298: warning: task definition for "test_bnn_condition_true" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:313: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:313: error: Malformed conditional expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:308: warning: task definition for "test_bnn_condition_false" has an empty port declaration list!
