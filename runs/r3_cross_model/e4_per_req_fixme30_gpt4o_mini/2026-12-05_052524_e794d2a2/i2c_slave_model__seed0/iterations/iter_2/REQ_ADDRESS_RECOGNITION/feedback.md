### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; start condition detected at                    0
DEBUG i2c_slave; stop condition detected at                10000
DEBUG i2c_slave; start condition detected at                40000
DEBUG i2c_slave; stop condition detected at                50000
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:66: FAIL: [REQ_ADDRESS_RECOGNITION] No acknowledgment received for address 0010000 and R/W 0
       Time: 110000 Scope: tb_REQ_ADDRESS_RECOGNITION.test_address_match
