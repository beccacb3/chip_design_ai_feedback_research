### Requirement Group `[REQ_ADDITION_SUBTRACTION]`
Requirement: When the enable signal is asserted, the module must perform either addition or subtraction
of the aligned mantissas based on the propagated operation mode. The result must be stored
in the sum or diff registers, and the sign of the result must be determined based on the
comparison of the operands.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:36: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:162: warning: task definition for "test_addition_operation" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:208: warning: task definition for "test_subtraction_operation" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:249: warning: task definition for "test_sum_overflow" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:272: warning: task definition for "test_no_sum_overflow" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:299: warning: task definition for "test_diff_shift_gt_exponent" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:326: warning: task definition for "test_diff_shift_et_55" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:353: warning: task definition for "test_a_magnitude_ge_b" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:387: warning: task definition for "test_b_magnitude_gt_a" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:77: error: Function tb_REQ_ADDITION_SUBTRACTION.unpack_double port sign is not an input port.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:77:      : Function arguments must be input ports.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:78: error: Function tb_REQ_ADDITION_SUBTRACTION.unpack_double port exponent is not an input port.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:78:      : Function arguments must be input ports.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:79: error: Function tb_REQ_ADDITION_SUBTRACTION.unpack_double port mantissa is not an input port.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:79:      : Function arguments must be input ports.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:100: assert: elaborate.cc:3838: failed assertion dscope->elab_stage() >= 3
Aborted (core dumped)
