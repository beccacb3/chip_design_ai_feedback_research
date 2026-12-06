### Requirement Group `[REQ_ALU_W_REGISTER_UPDATE]`
Requirement: The W register is updated on the rising clock edge. On reset, W is cleared. When CE is high, W is updated
to DO if WE_W (ALU_Op[9]) is set; otherwise W retains its value. When CE is low, W retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1 (reset_active) passed
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_W_REGISTER_UPDATE.sv:66: FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W = 00, expected 05
       Time: 66000 Scope: tb_REQ_ALU_W_REGISTER_UPDATE.apply_and_check
