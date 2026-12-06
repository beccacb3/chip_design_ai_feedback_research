### Requirement Group `[REQ_BRANCH_SKIP]`
Requirement: The core evaluates branch conditions and skip conditions. Branch conditions are based on the status flags. Skip conditions are based on the result of the operation (zero, non-zero, carry) or the branch condition. The skip flag rNSKP controls whether the next instruction is executed or skipped.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:127: warning: task definition for "init_test" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:140: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:148: warning: task definition for "wait_wb_transaction" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:345: warning: task definition for "test_skip_if_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:386: warning: task definition for "test_skip_if_not_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:424: warning: task definition for "test_skip_if_not_carry" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:463: warning: task definition for "test_skip_unconditional" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:490: warning: task definition for "test_skip_if_bcc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:572: warning: task definition for "test_all_branch_conditions" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:335: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:335: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:307: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:307: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:318: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:318: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:249: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:249: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:553: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:553: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:231: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:231: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:505: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:505: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:515: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:515: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:438: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:438: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:450: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:450: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:400: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:400: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:410: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:410: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:362: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:362: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:374: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:374: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:476: sorry: Net prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:476: error: The expression 'prog' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:632: sorry: Net basic_prog expects 1, but got 0.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_BRANCH_SKIP.sv:632: error: The expression 'basic_prog' cannot be implicitly cast to the target type.
32 error(s) during elaboration.
