### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write data to memory and verify storage
DEBUG i2c_slave; stop condition detected at                10000
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; command byte received (write) at               147000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at               448000
DEBUG i2c_slave; start condition detected at               463000
DEBUG i2c_slave; command byte received (write) at               590000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at               755000
DEBUG i2c_slave; command byte received (read) at               882000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 01 (2)
DEBUG i2c_slave; stop condition detected at              1054000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DATA_STORAGE.sv:178: FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x00. Expected 0xA5, got 0xZZ
       Time: 1059000 Scope: tb_REQ_WRITE_DATA_STORAGE.test_write_data_complete
