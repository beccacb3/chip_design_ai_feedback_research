### Requirement Group `[REQ_ALU_SHIFT_ROTATE]`
Requirement: The ALU performs operand manipulation based on S_Sel (ALU_Op[1:0]): pass B (00), swap nibbles of A (01),
shift right with carry (10), and shift left with carry (11). The result is stored in S.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_SHIFT_ROTATE.sv:75: FAIL: [REQ_ALU_SHIFT_ROTATE] swap_nibbles 0x3C: Expected DO=0xc3, got 0xa5
       Time: 36000 Scope: tb_REQ_ALU_SHIFT_ROTATE.check_result
