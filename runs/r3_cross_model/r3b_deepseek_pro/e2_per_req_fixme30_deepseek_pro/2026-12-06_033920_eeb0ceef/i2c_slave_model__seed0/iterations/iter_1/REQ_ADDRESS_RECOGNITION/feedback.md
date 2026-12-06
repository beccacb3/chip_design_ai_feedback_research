### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:37: warning: task definition for "i2c_start" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:53: warning: task definition for "i2c_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:119: warning: task definition for "init" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:179: warning: task definition for "test_address_match_write" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:217: warning: task definition for "test_address_match_read" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:255: warning: task definition for "test_address_mismatch" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:307: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:307: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:298: warning: task definition for "test_address_mismatch_multiple" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:333: warning: task definition for "test_address_match_after_mismatch" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:369: warning: task definition for "test_repeated_start_address_match" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_RECOGNITION.sv:402: warning: task definition for "test_address_edge_cases" has an empty port declaration list!
