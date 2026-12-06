### Requirement Group `[REQ_ALU_OPERAND_SELECTION]`
Requirement: The ALU selects operand A between KI and DI based on A_Sel, and operand B between W and 0 based on B_Sel.
Operand B is optionally inverted based on B_Inv. This selection occurs combinationally and feeds all subsequent
arithmetic and logical operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: Starting operand selection tests
INFO: Initializing W to 0xA5
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_OPERAND_SELECTION.sv:100: FAIL: [REQ_ALU_OPERAND_SELECTION] Failed to initialize W to a5, got 00
       Time: 66000 Scope: tb_REQ_ALU_OPERAND_SELECTION.init_w_register
