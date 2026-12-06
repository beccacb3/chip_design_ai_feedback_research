### Requirement Group `[REQ_ALU_W_REGISTER_UPDATE]`
Requirement: The W register is updated on the rising clock edge. On reset, W is cleared. When CE is high, W is updated
to DO if WE_W (ALU_Op[9]) is set; otherwise W retains its value. When CE is low, W retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Checking reset_active...
Checking write_enabled...
Checking write_disabled...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_W_REGISTER_UPDATE.sv:68: FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_disabled: W should retain 0x5A - Expected W=0x5a, Got W=0x00
       Time: 176000 Scope: tb_REQ_ALU_W_REGISTER_UPDATE.apply_and_check_w
