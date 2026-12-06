### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:28: warning: task definition for "check_start_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:35: warning: task definition for "check_stop_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:10: error: reg sda; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:10: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:10:      : Port 2 (sda) of i2c_slave_model is connected to sda
2 error(s) during elaboration.
