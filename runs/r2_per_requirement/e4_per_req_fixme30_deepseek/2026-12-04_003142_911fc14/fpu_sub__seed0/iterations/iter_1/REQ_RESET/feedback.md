### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, all internal registers and output registers
of the fpu_sub module are cleared to zero, initializing the module to a known
state. This includes operand decomposition registers, comparison flags,
alignment registers, subtraction registers, normalization shift registers,
and final output registers.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:45: warning: task definition for "test_reset_asserted" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:66: warning: task definition for "test_reset_asserted_with_enable" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:87: warning: task definition for "test_reset_after_operation" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:112: warning: task definition for "test_reset_with_different_inputs" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:141: warning: task definition for "test_reset_with_negative_numbers" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:158: warning: task definition for "test_reset_with_zero_operands" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:175: warning: task definition for "test_reset_with_max_values" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:192: warning: task definition for "test_reset_with_all_ones" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:209: warning: task definition for "test_reset_with_alternating_patterns" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:226: warning: task definition for "test_reset_with_random_patterns" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:269: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:269: error: malformed statement
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:243: warning: task definition for "test_reset_with_enable_toggle" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:321: warning: task definition for "test_reset_with_operand_changes" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:356: warning: task definition for "test_reset_with_all_inputs_changing" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:389: warning: task definition for "test_reset_multiple_cycles" has an empty port declaration list!
