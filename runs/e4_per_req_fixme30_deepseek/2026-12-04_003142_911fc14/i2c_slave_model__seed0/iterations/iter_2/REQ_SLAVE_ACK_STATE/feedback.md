### Requirement Group `[REQ_SLAVE_ACK_STATE]`
Requirement: In the slave_ack state, the module transitions to data state for read
operations (driving the MSB of mem_do onto SDA) or to get_mem_adr state
for write operations. The bit counter is reloaded for the next byte.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_SLAVE_ACK_STATE tests...
  Test: read_after_ack
DEBUG i2c_slave; start condition detected at               107000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:129: FAIL: [REQ_SLAVE_ACK_STATE] Data ACK - Expected ACK (SDA=0), got SDA=z
       Time: 408000 Scope: tb_REQ_SLAVE_ACK_STATE.check_ack
