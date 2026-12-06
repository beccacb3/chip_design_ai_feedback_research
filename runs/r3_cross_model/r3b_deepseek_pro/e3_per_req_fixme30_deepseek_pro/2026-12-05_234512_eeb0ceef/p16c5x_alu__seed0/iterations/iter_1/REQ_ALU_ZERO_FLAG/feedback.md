### Requirement Group `[REQ_ALU_ZERO_FLAG]`
Requirement: The zero flag Z is updated on the rising clock edge. On reset, Z is cleared. When CE is high, if Z_Sel
(ALU_Op[5]) is set, Z is set to Z_Tst (whether DO is zero). Otherwise, if WE_PSW is set, Z is set to DO[2];
otherwise Z retains its value. When CE is low, Z retains its value.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:41: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:132: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:132: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:149: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:149: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:167: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:167: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:186: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:186: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:196: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:196: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:211: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:211: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:226: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:226: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:239: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:239: error: Syntax error in task arguments.
