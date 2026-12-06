### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:28: warning: task definition for "start_condition" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:42: warning: task definition for "stop_condition" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:90: warning: task definition for "send_ack" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:104: warning: task definition for "send_nack" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:128: warning: task definition for "init_bus" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:137: warning: task definition for "test_read_continue" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:185: warning: task definition for "test_read_stop" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:229: warning: task definition for "test_write_continue" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:17: error: Unresolved net/uwire sda cannot have multiple drivers.
1 error(s) during elaboration.
