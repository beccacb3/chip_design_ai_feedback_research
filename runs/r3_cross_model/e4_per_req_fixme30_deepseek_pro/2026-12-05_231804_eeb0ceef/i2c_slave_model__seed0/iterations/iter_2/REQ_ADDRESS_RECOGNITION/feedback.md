### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test 1: Address Match - Write ===
DEBUG i2c_slave; stop condition detected at              1000000
DEBUG i2c_slave; start condition detected at              1500000
DEBUG i2c_slave; command byte received (write) at             10102000
  Address match write: ACK received correctly
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at             21500000
  Test 1 PASSED
=== Test 2: Address Match - Read ===
DEBUG i2c_slave; stop condition detected at             22500000
DEBUG i2c_slave; start condition detected at             23000000
DEBUG i2c_slave; command byte received (read) at             31602000
DEBUG i2c_slave; data block read xx from address 00 (1)
DEBUG i2c_slave; memcheck [0]=xx, [1]=xx, [2]=xx
  Address match read: ACK received correctly
  Test 2 PASSED
=== Test 3: Address Mismatch ===
DEBUG i2c_slave; data block read xx from address 01 (2)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:168: FAIL: [REQ_ADDRESS_RECOGNITION] Address mismatch: Expected NACK (1), got ACK (0)
       Time: 45500000 Scope: tb_REQ_ADDRESS_RECOGNITION.$unm_blk_26
