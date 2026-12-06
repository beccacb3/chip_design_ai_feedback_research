### Requirement Group `[REQ_READ_DATA_SHIFT_OUT]`
Requirement: In read operations, the module shifts out the data from mem_do on each
SCL cycle. When the byte is complete, it transitions to data_ack and
acknowledges if the memory address is still within the valid range.
The memory address is incremented after each byte.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing read_data_shift scenario...
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; command byte received (write) at               147000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at               445000
DEBUG i2c_slave; start condition detected at               465000
DEBUG i2c_slave; command byte received (write) at               592000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write 5a to address 01
DEBUG i2c_slave; stop condition detected at               890000
DEBUG i2c_slave; start condition detected at               910000
DEBUG i2c_slave; command byte received (write) at              1037000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at              1200000
DEBUG i2c_slave; start condition detected at              1220000
DEBUG i2c_slave; command byte received (read) at              1347000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=5a, [2]=xx
DEBUG i2c_slave; data block read 5a from address 01 (2)
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:127: FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected NACK from slave
       Time: 1495000 Scope: tb_REQ_READ_DATA_SHIFT_OUT.read_nack
