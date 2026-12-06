### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Starting REQ_READ_DATA_PRELOAD Tests ===
Test 1: Basic read preload from address 0
DEBUG i2c_slave; stop condition detected at              1000000
DEBUG i2c_slave; start condition detected at              1500000
DEBUG i2c_slave; command byte received (write) at             10252000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at             30500000
DEBUG i2c_slave; stop condition detected at             31500000
DEBUG i2c_slave; start condition detected at             32000000
DEBUG i2c_slave; command byte received (write) at             40752000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at             51000000
DEBUG i2c_slave; start condition detected at             51500000
DEBUG i2c_slave; command byte received (read) at             60252000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 01 (2)
DEBUG i2c_slave; stop condition detected at             71500000
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:188: FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch. Expected: a5, Got: ZZ
       Time: 72500000 Scope: tb_REQ_READ_DATA_PRELOAD.i2c_read_check_preload
