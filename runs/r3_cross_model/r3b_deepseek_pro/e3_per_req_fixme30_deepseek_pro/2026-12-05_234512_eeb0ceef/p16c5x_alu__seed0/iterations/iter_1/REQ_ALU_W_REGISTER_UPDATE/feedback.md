### Requirement Group `[REQ_ALU_W_REGISTER_UPDATE]`
Requirement: The W register is updated on the rising clock edge. On reset, W is cleared. When CE is high, W is updated
to DO if WE_W (ALU_Op[9]) is set; otherwise W retains its value. When CE is low, W retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Checking reset_active...
Checking write_enabled...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_W_REGISTER_UPDATE.sv:72: FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled with KI=0x55 - Expected W=0x55, Got W=0x00
       Time: 46000 Scope: tb_REQ_ALU_W_REGISTER_UPDATE.check_w_after_clock
