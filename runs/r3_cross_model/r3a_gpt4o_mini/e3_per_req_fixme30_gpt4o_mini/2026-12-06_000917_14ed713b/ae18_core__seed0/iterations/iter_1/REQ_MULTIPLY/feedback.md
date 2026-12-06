### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:88: warning: task definition for "test_multiply_operation" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:108: warning: task definition for "test_write_prodh" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:122: warning: task definition for "test_write_prodl" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:136: warning: task definition for "test_multiply_zero_operand" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:156: warning: task definition for "test_multiply_nonzero_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:176: warning: task definition for "test_multiply_maximum_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:212: warning: task definition for "trigger_multiply" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:234: error: dwb_dat_o is not a valid l-value in tb_REQ_MULTIPLY.write_prodh.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:243: error: dwb_dat_o is not a valid l-value in tb_REQ_MULTIPLY.write_prodl.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:26:      : dwb_dat_o is declared here as wire.
2 error(s) during elaboration.
