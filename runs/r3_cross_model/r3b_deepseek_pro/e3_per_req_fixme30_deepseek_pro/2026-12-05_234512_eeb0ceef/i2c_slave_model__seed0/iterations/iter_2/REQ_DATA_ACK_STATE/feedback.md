### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write operation - data_ack to data transition
DEBUG i2c_slave; stop condition detected at                51000
DEBUG i2c_slave; start condition detected at                61000
DEBUG i2c_slave; command byte received (write) at               147000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:102: FAIL: [REQ_DATA_ACK_STATE] Expected ACK bit low, got z
       Time: 162000 Scope: tb_REQ_DATA_ACK_STATE.send_byte
