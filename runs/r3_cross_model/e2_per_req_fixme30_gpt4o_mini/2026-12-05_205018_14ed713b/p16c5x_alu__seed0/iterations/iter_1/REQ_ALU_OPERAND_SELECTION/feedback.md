### Requirement Group `[REQ_ALU_OPERAND_SELECTION]`
Requirement: The ALU selects operand A between KI and DI based on A_Sel, and operand B between W and 0 based on B_Sel.
Operand B is optionally inverted based on B_Inv. This selection occurs combinationally and feeds all subsequent
arithmetic and logical operations.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:69: warning: task definition for "test_operand_selection" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:77: error: W is not a valid l-value in tb_REQ_ALU_OPERAND_SELECTION.test_operand_selection.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:17:      : W is declared here as wire.
1 error(s) during elaboration.
