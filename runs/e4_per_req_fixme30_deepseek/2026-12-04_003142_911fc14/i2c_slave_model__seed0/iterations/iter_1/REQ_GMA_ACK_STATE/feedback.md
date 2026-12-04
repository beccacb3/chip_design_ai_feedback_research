### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write operation - checking gma_ack to data transition
DEBUG i2c_slave; start condition detected at               110000
DEBUG i2c_slave; command byte received (write) at               237000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at               535000
Test 2: Read operation - checking gma_ack to data transition
DEBUG i2c_slave; start condition detected at               605000
DEBUG i2c_slave; command byte received (write) at               732000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at               895000
DEBUG i2c_slave; start condition detected at               925000
DEBUG i2c_slave; command byte received (read) at              1052000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_GMA_ACK_STATE.sv:171: FAIL: [REQ_GMA_ACK_STATE] Read data mismatch: expected 0xA5, got 0xZZ
       Time: 1190000 Scope: tb_REQ_GMA_ACK_STATE.$unm_blk_30
