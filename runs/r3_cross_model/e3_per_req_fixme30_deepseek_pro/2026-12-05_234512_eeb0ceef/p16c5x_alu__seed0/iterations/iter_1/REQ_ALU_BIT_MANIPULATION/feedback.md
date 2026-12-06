### Requirement Group `[REQ_ALU_BIT_MANIPULATION]`
Requirement: The ALU generates a bit mask Msk based on Bit (ALU_Op[2:0]). The mask is used to set or clear a specific bit
in DI based on Set (ALU_Op[3]). The result is stored in U. The masked bit is also available in T.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:179: FAIL: [REQ_ALU_BIT_MANIPULATION] Bit 0 clear: g mismatch. Expected 1, got 0
       Time: 30000 Scope: tb_REQ_ALU_BIT_MANIPULATION.$ivl_for_loop0.$ivl_for_loop1.$unm_blk_11
