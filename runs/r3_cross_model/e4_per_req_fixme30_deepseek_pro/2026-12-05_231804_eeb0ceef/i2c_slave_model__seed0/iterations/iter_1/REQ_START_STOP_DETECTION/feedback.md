### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:43: warning: task definition for "release_sda" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:48: warning: task definition for "gen_start" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:59: warning: task definition for "gen_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:70: warning: task definition for "wait_dut_settle" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:79: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:83: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:84: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:87: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:88: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:96: warning: task definition for "init_bus" has an empty port declaration list!
