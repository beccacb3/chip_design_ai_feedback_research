### Requirement Group `[REQ_ALU_DIGIT_CARRY_FLAG]`
Requirement: The digit carry flag DC is updated on the rising clock edge. On reset, DC is cleared. When CE is high, if
DC_Sel (ALU_Op[5] & ALU_Op[4]) is set, DC is set to C3 (carry from lower nibble addition). Otherwise, if
WE_PSW is set, DC is set to DO[1]; otherwise DC retains its value. When CE is low, DC retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_DIGIT_CARRY_FLAG.sv:79: FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to DO[1] when WE_PSW is active
       Time: 35000 Scope: tb_REQ_ALU_DIGIT_CARRY_FLAG
