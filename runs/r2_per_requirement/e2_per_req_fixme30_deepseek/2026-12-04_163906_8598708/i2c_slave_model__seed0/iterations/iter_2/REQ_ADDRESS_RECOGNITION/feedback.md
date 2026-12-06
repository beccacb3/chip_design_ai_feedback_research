### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; start condition detected at               110000
DEBUG i2c_slave; command byte received (write) at               237000
DEBUG i2c_slave; stop condition detected at               280000
DEBUG i2c_slave; start condition detected at               310000
DEBUG i2c_slave; command byte received (read) at               437000
DEBUG i2c_slave; data block read xx from address xx (1)
DEBUG i2c_slave; memcheck [0]=xx, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address xx (2)
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:80: FAIL: [REQ_ADDRESS_RECOGNITION] address_mismatch: Expected NACK (SDA high), got SDA=x
       Time: 655000 Scope: tb_REQ_ADDRESS_RECOGNITION.check_nack
