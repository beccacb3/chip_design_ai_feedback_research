### Requirement Group `[REQ_ALU_BIT_TEST]`
Requirement: The ALU tests a specific bit of DI using the mask Msk. When Tst (ALU_Op[8]) is set, the output g indicates
whether the tested bit is set (if Set is high) or clear (if Set is low). When Tst is low, g is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_BIT_TEST.sv:96: FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected 1, got 0 (bit=0, set=1, tst=1, present=1)
       Time: 26000 Scope: tb_REQ_ALU_BIT_TEST.test_bit
