### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:76: warning: task definition for "gen_scl_pulse" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:99: warning: task definition for "send_ack" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:110: warning: task definition for "send_nack" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:121: warning: task definition for "gen_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:134: warning: task definition for "gen_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:254: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:255: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:256: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:257: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:336: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:337: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:338: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:339: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:403: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:404: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:405: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:476: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:477: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:478: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:527: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:528: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:560: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:561: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:562: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:563: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:630: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:631: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:632: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:633: sorry: overriding the default variable lifetime is not yet supported.
