### Requirement Group `[REQ_ALU_BIT_TEST]`
Requirement: The ALU tests a specific bit of DI using the mask Msk. When Tst (ALU_Op[8]) is set, the output g indicates
whether the tested bit is set (if Set is high) or clear (if Set is low). When Tst is low, g is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_BIT_TEST.sv:75: FAIL: [REQ_ALU_BIT_TEST] Scenario 'test_set_bit_present bit 0': g = 0, expected 1
       Time: 61000 Scope: tb_REQ_ALU_BIT_TEST.drive_and_check_g
