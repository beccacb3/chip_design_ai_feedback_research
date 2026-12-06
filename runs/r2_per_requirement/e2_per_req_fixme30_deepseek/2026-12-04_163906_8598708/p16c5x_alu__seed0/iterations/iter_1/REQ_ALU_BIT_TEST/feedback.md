### Requirement Group `[REQ_ALU_BIT_TEST]`
Requirement: The ALU tests a specific bit of DI using the mask Msk. When Tst (ALU_Op[8]) is set, the output g indicates
whether the tested bit is set (if Set is high) or clear (if Set is low). When Tst is low, g is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_BIT_TEST.sv:90: FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected 1, got 0 (bit=0, set=1, tst=1, DI=1)
       Time: 30000 Scope: tb_REQ_ALU_BIT_TEST.do_bit_test
