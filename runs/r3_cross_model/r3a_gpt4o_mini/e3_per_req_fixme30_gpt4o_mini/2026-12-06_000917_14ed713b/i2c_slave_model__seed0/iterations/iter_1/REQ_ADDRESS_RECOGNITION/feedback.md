### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:72: warning: task definition for "test_address_mismatch" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:25: error: reg sda; cannot be driven by primitives or continuous assignment.
1 error(s) during elaboration.
