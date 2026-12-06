### Requirement Group `[REQ_ALU_OPERAND_SELECTION]`
Requirement: The ALU selects operand A between KI and DI based on A_Sel, and operand B between W and 0 based on B_Sel.
Operand B is optionally inverted based on B_Inv. This selection occurs combinationally and feeds all subsequent
arithmetic and logical operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:106: FAIL: [REQ_ALU_OPERAND_SELECTION] Scenario a_sel_immediate_b_sel_w_register_b_inverted: DO mismatch. Expected a5, got 00 (A=a5, B=00, Y=ff, V=a5)
       Time: 25000 Scope: tb_REQ_ALU_OPERAND_SELECTION.check_operand_selection
