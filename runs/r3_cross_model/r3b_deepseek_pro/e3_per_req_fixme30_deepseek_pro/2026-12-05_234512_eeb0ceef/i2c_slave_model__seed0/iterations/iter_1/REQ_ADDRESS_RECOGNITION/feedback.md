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
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:303: FAIL: [REQ_ADDRESS_RECOGNITION] Simulation timeout
       Time: 1000000000 Scope: tb_REQ_ADDRESS_RECOGNITION
