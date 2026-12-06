### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_READ_DATA_PRELOAD verification
==============================================
Test 1: Basic read preload scenario
DEBUG i2c_slave; start condition detected at              6000000
DEBUG i2c_slave; command byte received (write) at             18502000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a0 to address 00
DEBUG i2c_slave; stop condition detected at             48500000
DEBUG i2c_slave; start condition detected at             52500000
DEBUG i2c_slave; command byte received (write) at             65002000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write a1 to address 01
DEBUG i2c_slave; stop condition detected at             95000000
DEBUG i2c_slave; start condition detected at             99000000
DEBUG i2c_slave; command byte received (write) at            111502000
DEBUG i2c_slave; address received. adr=02, ack=1
DEBUG i2c_slave; data block write a2 to address 02
DEBUG i2c_slave; stop condition detected at            141500000
DEBUG i2c_slave; start condition detected at            145500000
DEBUG i2c_slave; command byte received (write) at            158002000
DEBUG i2c_slave; address received. adr=03, ack=1
DEBUG i2c_slave; data block write a3 to address 03
DEBUG i2c_slave; stop condition detected at            188000000
DEBUG i2c_slave; start condition detected at            192000000
DEBUG i2c_slave; command byte received (write) at            204502000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at            221000000
DEBUG i2c_slave; command byte received (read) at            233502000
DEBUG i2c_slave; data block read a0 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a0, [1]=a1, [2]=a2
DEBUG i2c_slave; data block read a1 from address 01 (2)
DEBUG i2c_slave; stop condition detected at            250000000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:185: FAIL: [REQ_READ_DATA_PRELOAD] Preload verification failed at addr 0x0. Expected 0xa0, got 0xZ0
       Time: 253000000 Scope: tb_REQ_READ_DATA_PRELOAD.test_read_preload_scenario
