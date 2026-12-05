### Requirement Group `[REQ_ALU_CARRY_FLAG]`
Requirement: On a rising clock edge, reset clears C. Otherwise, when CE is high and C_Sel is set, C receives C7 for addition or the selected operand bit for other output modes. S_Dir selects A[7] when high and A[0] when low. For shift operations these correspond to left and right shifts respectively. When C_Sel is low, WE_PSW enables loading DO[0]; otherwise C holds. C also holds when CE is low.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:34: error: ';' is an invalid port declaration separator.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:35: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:53: warning: task definition for "test_reset_active" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:75: warning: task definition for "test_carry_from_addition" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:93: warning: task definition for "test_psw_write_enabled" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:110: warning: task definition for "test_psw_write_disabled" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:126: warning: task definition for "test_clock_disabled" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:142: warning: task definition for "test_carry_from_shift_right" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_CARRY_FLAG.sv:160: warning: task definition for "test_carry_from_shift_left" has an empty port declaration list!
