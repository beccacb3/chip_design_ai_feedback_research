### Requirement Group `[REQ_DATA_ACK_STATE]`
Requirement: In the data_ack state, the module handles the acknowledgment after a data
byte. For read operations, it checks the received bit to decide whether
to continue (state=data) or stop (state=idle). For write operations, it
transitions back to data state. The bit counter is reloaded.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing read_continue scenario...
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               120000
DEBUG i2c_slave; command byte received (write) at               372000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at               970000
DEBUG i2c_slave; start condition detected at              1000000
DEBUG i2c_slave; command byte received (write) at              1252000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at              1580000
DEBUG i2c_slave; command byte received (read) at              1832000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 01 (2)
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_ACK_STATE.sv:146: FAIL: [REQ_DATA_ACK_STATE] Read data mismatch. Expected 0xA5, got 0xZZ
       Time: 2170000 Scope: tb_REQ_DATA_ACK_STATE.test_read_continue
