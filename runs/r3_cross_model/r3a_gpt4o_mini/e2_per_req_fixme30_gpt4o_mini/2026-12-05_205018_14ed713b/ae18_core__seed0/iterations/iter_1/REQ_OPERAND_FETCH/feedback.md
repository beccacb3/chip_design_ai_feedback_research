### Requirement Group `[REQ_OPERAND_FETCH]`
Requirement: The core fetches operands for instruction execution. Operands can come from the working register, file registers (via data memory), immediate values, or bit masks. The effective address for file register access is computed based on the bank select register, sign extension, or literal address. The data memory bus is driven with the appropriate address and strobe for file register reads.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:67: warning: task definition for "perform_tests" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:94: warning: task definition for "initialize_memory" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:111: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:113: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:105: warning: task definition for "check_operand_from_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:123: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:125: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:119: warning: task definition for "check_operand_from_literal" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:135: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:137: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:131: warning: task definition for "check_target_from_file" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:147: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:149: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:143: warning: task definition for "check_target_from_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:159: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:161: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:155: warning: task definition for "check_effective_addr_bsa" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:171: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:173: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:167: warning: task definition for "check_indirect_fsr0" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:183: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:185: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:179: warning: task definition for "check_indirect_fsr2" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:195: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:197: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:191: warning: task definition for "check_postinc_fsr1" has an empty port declaration list!
