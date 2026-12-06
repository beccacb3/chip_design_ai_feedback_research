### Requirement Group `[REQ_ALU_CARRY_FLAG]`
Requirement: On a rising clock edge, reset clears C. Otherwise, when CE is high and C_Sel is set, C receives C7 for addition or the selected operand bit for other output modes. S_Dir selects A[7] when high and A[0] when low. For shift operations these correspond to left and right shifts respectively. When C_Sel is low, WE_PSW enables loading DO[0]; otherwise C holds. C also holds when CE is low.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:80: FAIL: [REQ_ALU_CARRY_FLAG] Carry not held when WE_PSW is enabled
       Time: 45000 Scope: tb_REQ_ALU_CARRY_FLAG
