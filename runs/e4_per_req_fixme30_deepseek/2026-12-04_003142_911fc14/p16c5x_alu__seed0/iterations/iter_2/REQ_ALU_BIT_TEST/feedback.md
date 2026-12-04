### Requirement Group `[REQ_ALU_BIT_TEST]`
Requirement: The ALU tests a specific bit of DI using the mask Msk. When Tst (ALU_Op[8]) is set, the output g indicates
whether the tested bit is set (if Set is high) or clear (if Set is low). When Tst is low, g is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_BIT_TEST.sv:82: FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present: g = 0, expected 1 (DI=08, bit=3, set=1, tst=1)
       Time: 36000 Scope: tb_REQ_ALU_BIT_TEST.check_bit_test
