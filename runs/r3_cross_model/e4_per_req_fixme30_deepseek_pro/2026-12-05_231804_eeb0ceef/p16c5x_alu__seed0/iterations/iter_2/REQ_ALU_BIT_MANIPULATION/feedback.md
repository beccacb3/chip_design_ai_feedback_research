### Requirement Group `[REQ_ALU_BIT_MANIPULATION]`
Requirement: The ALU generates a bit mask Msk based on Bit (ALU_Op[2:0]). The mask is used to set or clear a specific bit
in DI based on Set (ALU_Op[3]). The result is stored in U. The masked bit is also available in T.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing bit manipulation with DI=0x55
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_BIT_MANIPULATION.sv:75: FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=0, Set=1, DI=0x55: Expected DO=0x55, got 0x00
       Time: 45000 Scope: tb_REQ_ALU_BIT_MANIPULATION.check_bit_op
