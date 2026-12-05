### Requirement Group `[REQ_ALU_OPERAND_SELECTION]`
Requirement: The ALU selects operand A between KI and DI based on A_Sel, and operand B between W and 0 based on B_Sel.
Operand B is optionally inverted based on B_Inv. This selection occurs combinationally and feeds all subsequent
arithmetic and logical operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:135: FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_immediate: Expected DO=0x07, got 0x01
       Time: 46000 Scope: tb_REQ_ALU_OPERAND_SELECTION.check_operand_selection
