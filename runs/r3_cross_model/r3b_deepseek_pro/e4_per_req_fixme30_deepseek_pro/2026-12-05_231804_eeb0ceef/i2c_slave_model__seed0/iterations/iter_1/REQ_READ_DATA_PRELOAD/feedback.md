### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_READ_DATA_PRELOAD tests...
DEBUG i2c_slave; stop condition detected at              1000000
DEBUG i2c_slave; start condition detected at              1500000
DEBUG i2c_slave; command byte received (write) at             10502000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a0 to address 00
DEBUG i2c_slave; stop condition detected at             32000000
DEBUG i2c_slave; start condition detected at             32500000
DEBUG i2c_slave; stop condition detected at             33500000
DEBUG i2c_slave; start condition detected at             34000000
DEBUG i2c_slave; command byte received (write) at             43002000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write a1 to address 01
DEBUG i2c_slave; stop condition detected at             64500000
DEBUG i2c_slave; start condition detected at             65000000
DEBUG i2c_slave; stop condition detected at             66000000
DEBUG i2c_slave; start condition detected at             66500000
DEBUG i2c_slave; command byte received (write) at             75502000
DEBUG i2c_slave; address received. adr=02, ack=1
DEBUG i2c_slave; data block write a2 to address 02
DEBUG i2c_slave; stop condition detected at             97000000
DEBUG i2c_slave; start condition detected at             97500000
DEBUG i2c_slave; stop condition detected at             98500000
DEBUG i2c_slave; start condition detected at             99000000
DEBUG i2c_slave; command byte received (write) at            108002000
DEBUG i2c_slave; address received. adr=03, ack=1
DEBUG i2c_slave; data block write a3 to address 03
DEBUG i2c_slave; stop condition detected at            129500000
DEBUG i2c_slave; start condition detected at            130000000
DEBUG i2c_slave; stop condition detected at            131000000
DEBUG i2c_slave; start condition detected at            131500000
DEBUG i2c_slave; command byte received (write) at            140502000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at            151500000
DEBUG i2c_slave; start condition detected at            152000000
DEBUG i2c_slave; command byte received (read) at            161002000
DEBUG i2c_slave; data block read a0 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a0, [1]=a1, [2]=a2
DEBUG i2c_slave; data block read a1 from address 01 (2)
DEBUG i2c_slave; stop condition detected at            173000000
DEBUG i2c_slave; start condition detected at            173500000
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:220: FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at address 0. Expected: a0, Got: Z0
       Time: 174500000 Scope: tb_REQ_READ_DATA_PRELOAD.$unm_blk_35
