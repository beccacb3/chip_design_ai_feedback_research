### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Test 1: write_data_complete - Single byte write
DEBUG i2c_slave; start condition detected at               250000
DEBUG i2c_slave; command byte received (write) at              1127000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at              3150000
DEBUG i2c_slave; start condition detected at              3200000
DEBUG i2c_slave; stop condition detected at              3250000
DEBUG i2c_slave; start condition detected at              3300000
DEBUG i2c_slave; command byte received (write) at              4177000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at              5200000
DEBUG i2c_slave; start condition detected at              5250000
DEBUG i2c_slave; command byte received (read) at              6127000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 01 (2)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DATA_STORAGE.sv:251: FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at address 0x00: expected 0xa5, got 0xZZ
       Time: 7350000 Scope: tb_REQ_WRITE_DATA_STORAGE.verify_memory
