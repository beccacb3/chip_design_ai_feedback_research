### Requirement Group `[REQ_SLAVE_ACK_STATE]`
Requirement: In the slave_ack state, the module transitions to data state for read
operations (driving the MSB of mem_do onto SDA) or to get_mem_adr state
for write operations. The bit counter is reloaded for the next byte.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_after_ack scenario...
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               107000
DEBUG i2c_slave; command byte received (write) at               210000
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:184: FAIL: [REQ_SLAVE_ACK_STATE] Write after ACK - SDA not released for memory address
       Time: 239000 Scope: tb_REQ_SLAVE_ACK_STATE.check_state_after_ack
