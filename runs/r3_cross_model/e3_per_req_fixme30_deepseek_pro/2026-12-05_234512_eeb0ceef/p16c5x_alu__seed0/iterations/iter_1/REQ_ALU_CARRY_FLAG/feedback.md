### Requirement Group `[REQ_ALU_CARRY_FLAG]`
Requirement: On a rising clock edge, reset clears C. Otherwise, when CE is high and C_Sel is set, C receives C7 for addition or the selected operand bit for other output modes. S_Dir selects A[7] when high and A[0] when low. For shift operations these correspond to left and right shifts respectively. When C_Sel is low, WE_PSW enables loading DO[0]; otherwise C holds. C also holds when CE is low.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: reset_active - C=0 after reset
Testing addition encoding...
Trying alternative encoding...
Could not find C_Sel encoding, trying more combinations...
Test: carry_from_addition
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:61: FAIL: [REQ_ALU_CARRY_FLAG] carry_from_addition - 0xFF+0x01 - Expected C=1, got C=0
       Time: 126000 Scope: tb_REQ_ALU_CARRY_FLAG.check_carry_after_edge
