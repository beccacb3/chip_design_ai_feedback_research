### Requirement Group `[REQ_ALU_EXECUTION]`
Requirement: The core executes arithmetic and logical operations on the fetched operands. Supported operations include add, add with carry, subtract, subtract with borrow, negate, rotate left/right with/without carry, swap, AND, OR, XOR, and multiply. The result is stored in rRESULT and the carry flag is computed for operations that affect it.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:67: warning: task definition for "run_tests" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:90: warning: task definition for "test_alu_add" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:98: warning: task definition for "test_alu_addc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:106: warning: task definition for "test_alu_sub" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:114: warning: task definition for "test_alu_subc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:122: warning: task definition for "test_alu_neg" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:130: warning: task definition for "test_alu_rrc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:138: warning: task definition for "test_alu_rlc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:146: warning: task definition for "test_alu_rrnc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:154: warning: task definition for "test_alu_rlnc" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:162: warning: task definition for "test_alu_swap" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:170: warning: task definition for "test_alu_and" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:178: warning: task definition for "test_alu_ior" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:186: warning: task definition for "test_alu_xor" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:194: warning: task definition for "test_add_zero_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:202: warning: task definition for "test_add_maximum_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:210: warning: task definition for "test_subtract_equal_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:218: warning: task definition for "test_subtract_smaller_target" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:232: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:232: error: Malformed conditional expression.
