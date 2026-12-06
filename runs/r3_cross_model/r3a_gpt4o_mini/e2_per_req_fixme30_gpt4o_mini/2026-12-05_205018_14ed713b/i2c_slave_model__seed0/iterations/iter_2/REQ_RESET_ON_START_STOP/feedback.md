### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:25: warning: task definition for "start_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:35: warning: task definition for "stop_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:27: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.start_condition.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:5:      : sda is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:30: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.start_condition.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:5:      : sda is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:38: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.stop_condition.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:5:      : sda is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:40: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.stop_condition.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:5:      : sda is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:21: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:5:      : sda is declared here as tri.
Elaboration failed
