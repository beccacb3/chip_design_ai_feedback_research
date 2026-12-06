### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_DATA_ACK_STATE tests...
DEBUG i2c_slave; stop condition detected at              2500000
DEBUG i2c_slave; start condition detected at              2750000
DEBUG i2c_slave; command byte received (write) at             11252000
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_ACK_STATE.sv:424: FAIL: [REQ_DATA_ACK_STATE] Simulation timeout - tests did not complete
       Time: 10000000000 Scope: tb_REQ_DATA_ACK_STATE
