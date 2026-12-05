### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Test 1: Write operation - checking gma_ack transition
DEBUG i2c_slave; start condition detected at                10000
DEBUG i2c_slave; command byte received (write) at               137000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at               443000
Test 2: Read operation - checking gma_ack transition
DEBUG i2c_slave; start condition detected at               448000
DEBUG i2c_slave; command byte received (write) at               575000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write 21 to address 00
DEBUG i2c_slave; data block write zz to address 01
DEBUG i2c_slave; stop condition detected at              1030000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_GMA_ACK_STATE.sv:213: FAIL: [REQ_GMA_ACK_STATE] Read data mismatch after gma_ack transition
       Time: 1035000 Scope: tb_REQ_GMA_ACK_STATE.test_gma_ack_state
