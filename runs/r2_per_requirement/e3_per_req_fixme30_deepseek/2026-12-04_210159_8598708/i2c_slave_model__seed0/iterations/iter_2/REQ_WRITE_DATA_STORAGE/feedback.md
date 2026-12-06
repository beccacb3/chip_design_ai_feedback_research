### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; command byte received (write) at               272000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a0 to address 00
DEBUG i2c_slave; stop condition detected at               870000
DEBUG i2c_slave; start condition detected at               910000
DEBUG i2c_slave; command byte received (read) at              1162000
DEBUG i2c_slave; data block read xx from address 01 (1)
DEBUG i2c_slave; memcheck [0]=a0, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 02 (2)
DEBUG i2c_slave; data block read xx from address 03 (2)
DEBUG i2c_slave; stop condition detected at              2070000
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DATA_STORAGE.sv:180: FAIL: [REQ_WRITE_DATA_STORAGE] Write/read mismatch at addr 0: expected a0, got zz
       Time: 2090000 Scope: tb_REQ_WRITE_DATA_STORAGE.test_write_data_complete
