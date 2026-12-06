### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                10000
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; command byte received (write) at               187000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at               580000
DEBUG i2c_slave; start condition detected at               600000
DEBUG i2c_slave; command byte received (write) at               767000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at               980000
DEBUG i2c_slave; command byte received (read) at              1147000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 01 (2)
DEBUG i2c_slave; stop condition detected at              1360000
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:173: FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch: expected a5, got ZZ
       Time: 1370000 Scope: tb_REQ_READ_DATA_PRELOAD.test_read_preload
