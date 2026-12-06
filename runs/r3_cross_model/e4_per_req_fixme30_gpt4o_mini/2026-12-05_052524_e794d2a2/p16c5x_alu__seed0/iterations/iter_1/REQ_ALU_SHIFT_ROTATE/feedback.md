### Requirement Group `[REQ_ALU_SHIFT_ROTATE]`
Requirement: The ALU performs operand manipulation based on S_Sel (ALU_Op[1:0]): pass B (00), swap nibbles of A (01),
shift right with carry (10), and shift left with carry (11). The result is stored in S.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_SHIFT_ROTATE.sv:96: FAIL: [REQ_ALU_SHIFT_ROTATE] swap_nibbles failed. Expected: 5a, Got: a6
       Time: 30000 Scope: tb_REQ_ALU_SHIFT_ROTATE.swap_nibbles
