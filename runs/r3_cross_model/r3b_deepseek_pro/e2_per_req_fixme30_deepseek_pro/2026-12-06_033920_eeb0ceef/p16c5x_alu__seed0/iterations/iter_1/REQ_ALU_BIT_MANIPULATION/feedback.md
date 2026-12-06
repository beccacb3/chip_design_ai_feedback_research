### Requirement Group `[REQ_ALU_BIT_MANIPULATION]`
Requirement: The ALU generates a bit mask Msk based on Bit (ALU_Op[2:0]). The mask is used to set or clear a specific bit
in DI based on Set (ALU_Op[3]). The result is stored in U. The masked bit is also available in T.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:220: FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=0 Set=0 DI=0x00: Expected g=0, got 1
       Time: 40000 Scope: tb_REQ_ALU_BIT_MANIPULATION
