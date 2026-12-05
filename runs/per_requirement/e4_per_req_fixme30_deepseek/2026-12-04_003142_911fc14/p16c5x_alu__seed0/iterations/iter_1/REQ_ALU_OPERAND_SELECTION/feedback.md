### Requirement Group `[REQ_ALU_OPERAND_SELECTION]`
Requirement: The ALU selects operand A between KI and DI based on A_Sel, and operand B between W and 0 based on B_Sel.
Operand B is optionally inverted based on B_Inv. This selection occurs combinationally and feeds all subsequent
arithmetic and logical operations.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:41: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:28: error: reg W; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:28: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:28:      : Port 11 (W) of P16C5x_ALU is connected to W
2 error(s) during elaboration.
