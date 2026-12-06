### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
TEST 1: GMA_ACK to DATA transition for WRITE operation
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               600000
DEBUG i2c_slave; command byte received (write) at              9902000
DEBUG i2c_slave; address received. adr=02, ack=1
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:182: FAIL: [REQ_GMA_ACK_STATE] After memory address ACK, should be in GMA_ACK - Expected state=3 but got state=4
       Time: 20990000 Scope: tb_REQ_GMA_ACK_STATE.check_state
