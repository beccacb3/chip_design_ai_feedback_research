### Requirement Group `[REQ_ALU_BIT_TEST]`
Requirement: The ALU tests a specific bit of DI using the mask Msk. When Tst (ALU_Op[8]) is set, the output g indicates
whether the tested bit is set (if Set is high) or clear (if Set is low). When Tst is low, g is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
[REQ_ALU_BIT_TEST] Starting bit test verification...
[REQ_ALU_BIT_TEST] Test: test_set_bit_present
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_BIT_TEST.sv:100: FAIL: [REQ_ALU_BIT_TEST] DI=0x01, Set=1, Tst=1, Bit=0: expected g=1, got g=0
       Time: 36000 Scope: tb_REQ_ALU_BIT_TEST.check_bit_test
