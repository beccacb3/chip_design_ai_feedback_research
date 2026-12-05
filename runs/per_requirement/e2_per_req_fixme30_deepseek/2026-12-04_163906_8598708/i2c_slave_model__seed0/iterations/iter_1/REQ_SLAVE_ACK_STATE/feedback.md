### Requirement Group `[REQ_SLAVE_ACK_STATE]`
Requirement: In the slave_ack state, the module transitions to data state for read
operations (driving the MSB of mem_do onto SDA) or to get_mem_adr state
for write operations. The bit counter is reloaded for the next byte.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:30: warning: task definition for "start_condition" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:44: warning: task definition for "stop_condition" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:102: warning: task definition for "send_ack" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:115: warning: task definition for "send_nack" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:127: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:177: error: Syntax error in task/function port declaration.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:178: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:179: Syntax in assignment statement l-value.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:203: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:207: warning: task definition for "test_write_after_ack" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:248: warning: task definition for "test_bit_counter_reload" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:303: warning: task definition for "test_read_msb_after_ack" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:357: warning: task definition for "test_write_transition" has an empty port declaration list!
