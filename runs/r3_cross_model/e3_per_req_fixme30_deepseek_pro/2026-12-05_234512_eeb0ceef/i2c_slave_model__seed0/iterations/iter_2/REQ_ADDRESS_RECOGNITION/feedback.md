### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Address Match - Write Operation
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               350000
DEBUG i2c_slave; command byte received (write) at              9102000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write aa to address 00
DEBUG i2c_slave; stop condition detected at             28603000
Test 1 PASSED
Test 2: Address Match - Read Operation
DEBUG i2c_slave; stop condition detected at             29353000
DEBUG i2c_slave; start condition detected at             29603000
DEBUG i2c_slave; command byte received (write) at             38355000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write 55 to address 01
DEBUG i2c_slave; stop condition detected at             57856000
DEBUG i2c_slave; stop condition detected at             58606000
DEBUG i2c_slave; start condition detected at             58856000
DEBUG i2c_slave; command byte received (read) at             67608000
DEBUG i2c_slave; data block read xx from address 02 (1)
DEBUG i2c_slave; memcheck [0]=aa, [1]=55, [2]=xx
DEBUG i2c_slave; data block read xx from address 03 (2)
DEBUG i2c_slave; stop condition detected at             78115000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:169: FAIL: [REQ_ADDRESS_RECOGNITION] Read data mismatch. Expected 0x55, got 0xxx
       Time: 78865000 Scope: tb_REQ_ADDRESS_RECOGNITION.$unm_blk_31
