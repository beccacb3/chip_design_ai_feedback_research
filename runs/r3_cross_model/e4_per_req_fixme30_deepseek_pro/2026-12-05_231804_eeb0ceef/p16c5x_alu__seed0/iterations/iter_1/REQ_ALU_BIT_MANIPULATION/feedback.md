### Requirement Group `[REQ_ALU_BIT_MANIPULATION]`
Requirement: The ALU generates a bit mask Msk based on Bit (ALU_Op[2:0]). The mask is used to set or clear a specific bit
in DI based on Set (ALU_Op[3]). The result is stored in U. The masked bit is also available in T.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:41: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:54: warning: task definition for "wait_cycle" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:152: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:153: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:154: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:155: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:171: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:172: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:173: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:174: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:190: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:191: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:192: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:193: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:209: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:210: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:211: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:212: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:228: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:230: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:231: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:232: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:248: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:249: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:250: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:251: sorry: overriding the default variable lifetime is not yet supported.
