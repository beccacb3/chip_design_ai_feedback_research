### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Test 1: Address match with write
DEBUG i2c_slave; start condition detected at                12000
DEBUG i2c_slave; command byte received (write) at                87000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:223: FAIL: [REQ_ADDRESS_RECOGNITION] Address write ack - Expected ACK (SDA low)
       Time: 101000 Scope: tb_REQ_ADDRESS_RECOGNITION.check_ack
