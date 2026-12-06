### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:36: warning: task definition for "i2c_start" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:50: warning: task definition for "i2c_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:125: warning: task definition for "wait_scl_low" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:156: warning: task definition for "test_address_match_write" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:209: warning: task definition for "test_address_match_read" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:238: warning: task definition for "test_address_mismatch" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:294: error: 'tb_REQ_ADDRESS_RECOGNITION' has already been declared in this scope.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:3:      : It was declared here as a module.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:324: warning: task definition for "i2c_start" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:338: warning: task definition for "i2c_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:548: Module tb_REQ_ADDRESS_RECOGNITION was already declared here: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:3
