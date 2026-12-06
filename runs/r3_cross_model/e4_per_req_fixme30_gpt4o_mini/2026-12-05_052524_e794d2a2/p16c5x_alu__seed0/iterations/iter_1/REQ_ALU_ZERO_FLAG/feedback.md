### Requirement Group `[REQ_ALU_ZERO_FLAG]`
Requirement: The zero flag Z is updated on the rising clock edge. On reset, Z is cleared. When CE is high, if Z_Sel
(ALU_Op[5]) is set, Z is set to Z_Tst (whether DO is zero). Otherwise, if WE_PSW is set, Z is set to DO[2];
otherwise Z retains its value. When CE is low, Z retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ZERO_FLAG.sv:111: FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst did not indicate non-zero result
       Time: 130000 Scope: tb_REQ_ALU_ZERO_FLAG
