### Requirement Group `[REQ_ALU_BIT_MANIPULATION]`
Requirement: The ALU generates a bit mask Msk based on Bit (ALU_Op[2:0]). The mask is used to set or clear a specific bit
in DI based on Set (ALU_Op[3]). The result is stored in U. The masked bit is also available in T.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:86: FAIL: [REQ_ALU_BIT_MANIPULATION] Expected mask for bit 0: 01, got: 00
       Time: 30000 Scope: tb_REQ_ALU_BIT_MANIPULATION.test_bit_masks
