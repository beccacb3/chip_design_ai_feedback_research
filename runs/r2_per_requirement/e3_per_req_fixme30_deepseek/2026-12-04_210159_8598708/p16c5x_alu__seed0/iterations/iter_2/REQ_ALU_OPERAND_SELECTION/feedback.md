### Requirement Group `[REQ_ALU_OPERAND_SELECTION]`
Requirement: The ALU selects operand A between KI and DI based on A_Sel, and operand B between W and 0 based on B_Sel.
Operand B is optionally inverted based on B_Inv. This selection occurs combinationally and feeds all subsequent
arithmetic and logical operations.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:42: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:110: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:107: warning: task definition for "discover_add_ki_opcode" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:233: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:235: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:235: error: Syntax error in task arguments.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:237: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:237: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:243: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:243: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:233: error: Incomprehensible for loop.
