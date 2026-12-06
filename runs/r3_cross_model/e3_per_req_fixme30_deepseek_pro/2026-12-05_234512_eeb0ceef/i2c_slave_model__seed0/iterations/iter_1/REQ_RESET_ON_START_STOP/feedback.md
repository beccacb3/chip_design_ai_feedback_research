### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:35: warning: task definition for "gen_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:52: warning: task definition for "gen_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:124: warning: task definition for "check_idle_state" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:147: warning: task definition for "drive_to_non_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:159: warning: task definition for "drive_to_data_state" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:172: warning: task definition for "test_start_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:217: warning: task definition for "test_stop_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:261: warning: task definition for "test_start_reset_from_data" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:303: warning: task definition for "test_stop_reset_from_data" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:346: warning: task definition for "test_start_reset_during_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:390: warning: task definition for "test_stop_reset_during_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:435: warning: task definition for "test_multiple_starts" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:480: warning: task definition for "test_multiple_stops" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:545: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:545: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:527: warning: task definition for "test_start_during_address" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:592: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:592: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:574: warning: task definition for "test_stop_during_address" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:622: warning: task definition for "test_start_during_data_write" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:669: warning: task definition for "test_stop_during_data_write" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:717: warning: task definition for "test_start_during_data_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:769: warning: task definition for "test_stop_during_data_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:822: warning: task definition for "test_start_from_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:858: warning: task definition for "test_stop_from_idle" has an empty port declaration list!
