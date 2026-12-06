### Requirement Group `[REQ_SLAVE_ACK_STATE]`
Requirement: In the slave_ack state, the module transitions to data state for read
operations (driving the MSB of mem_do onto SDA) or to get_mem_adr state
for write operations. The bit counter is reloaded for the next byte.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:25: warning: task definition for "start_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:34: warning: task definition for "stop_condition" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:44: syntax error
I give up.
