### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing read_continue scenario...
DEBUG i2c_slave; stop condition detected at                10000
DEBUG i2c_slave; start condition detected at                12000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:118: FAIL: [REQ_DATA_ACK_STATE] Expected ACK from slave
       Time: 94000 Scope: tb_REQ_DATA_ACK_STATE.check_ack
