### Requirement Group `[REQ_SLAVE_ACK_STATE]`
Requirement: In the slave_ack state, the module transitions to data state for read
operations (driving the MSB of mem_do onto SDA) or to get_mem_adr state
for write operations. The bit counter is reloaded for the next byte.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test 1: Write operation - verify transition to get_mem_adr state ===
DEBUG i2c_slave; stop condition detected at              2000000
DEBUG i2c_slave; start condition detected at              2100000
DEBUG i2c_slave; stop condition detected at              5100000
DEBUG i2c_slave; start condition detected at              6100000
DEBUG i2c_slave; stop condition detected at             11100000
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SLAVE_ACK_STATE.sv:79: FAIL: [REQ_SLAVE_ACK_STATE] Expected ACK (SDA low) but got z
       Time: 12100000 Scope: tb_REQ_SLAVE_ACK_STATE.send_byte
