### Requirement Group `[REQ_ALU_W_REGISTER_UPDATE]`
Requirement: The W register is updated on the rising clock edge. On reset, W is cleared. When CE is high, W is updated
to DO if WE_W (ALU_Op[9]) is set; otherwise W retains its value. When CE is low, W retains its value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_W_REGISTER_UPDATE.sv:76: FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled_0xA5: W = 00, DO = ff, expected W == DO
       Time: 76000 Scope: tb_REQ_ALU_W_REGISTER_UPDATE.write_cycle
