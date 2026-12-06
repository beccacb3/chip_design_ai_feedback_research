### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:59: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.i2c_send_byte.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:64: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.i2c_send_byte.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:30: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.i2c_start.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:33: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.i2c_start.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:43: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.i2c_stop.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:46: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.i2c_stop.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:136: error: sda is not a valid l-value in tb_REQ_RESET_ON_START_STOP.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:6:      : sda is declared here as wire.
7 error(s) during elaboration.
