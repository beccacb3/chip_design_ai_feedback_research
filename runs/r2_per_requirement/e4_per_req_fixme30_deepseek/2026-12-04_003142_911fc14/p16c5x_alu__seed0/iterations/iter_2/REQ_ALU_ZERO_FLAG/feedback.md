### Requirement Group `[REQ_ALU_ZERO_FLAG]`
Requirement: The zero flag Z is updated on the rising clock edge. On reset, Z is cleared. When CE is high, if Z_Sel
(ALU_Op[5]) is set, Z is set to Z_Tst (whether DO is zero). Otherwise, if WE_PSW is set, Z is set to DO[2];
otherwise Z retains its value. When CE is low, Z retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: reset_active
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:107: FAIL: [REQ_ALU_ZERO_FLAG] zero_test_zero_result: Expected Z=1, got Z=0
       Time: 36000 Scope: tb_REQ_ALU_ZERO_FLAG.check_z
