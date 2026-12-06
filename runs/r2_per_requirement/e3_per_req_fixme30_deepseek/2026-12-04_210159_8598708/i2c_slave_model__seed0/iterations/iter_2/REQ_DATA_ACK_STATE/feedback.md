### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:20: warning: task definition for "start_condition" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:34: warning: task definition for "stop_condition" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:82: warning: task definition for "send_ack" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:96: warning: task definition for "send_nack" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:120: warning: task definition for "init_bus" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:129: warning: task definition for "test_read_continue" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:177: warning: task definition for "test_read_stop" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:221: warning: task definition for "test_write_continue" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:122: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.init_bus.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:70: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.read_byte.$ivl_for_loop1.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:86: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.send_ack.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:53: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.send_byte.$ivl_for_loop0.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:100: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.send_nack.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:22: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.start_condition.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:26: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.start_condition.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:38: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.stop_condition.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:42: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.stop_condition.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:264: error: sda is not a valid l-value in tb_REQ_DATA_ACK_STATE.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:4:      : sda is declared here as wire.
10 error(s) during elaboration.
