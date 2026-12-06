### Requirement Group `[REQ_ALU_DIGIT_CARRY_FLAG]`
Requirement: The digit carry flag DC is updated on the rising clock edge. On reset, DC is cleared. When CE is high, if
DC_Sel (ALU_Op[5] & ALU_Op[4]) is set, DC is set to C3 (carry from lower nibble addition). Otherwise, if
WE_PSW is set, DC is set to DO[1]; otherwise DC retains its value. When CE is low, DC retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_DIGIT_CARRY_FLAG.sv:67: FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] digit_carry_selected_C3_1 - DC mismatch. Expected 1, got 0
       Time: 55000 Scope: tb_REQ_ALU_DIGIT_CARRY_FLAG.check_DC
