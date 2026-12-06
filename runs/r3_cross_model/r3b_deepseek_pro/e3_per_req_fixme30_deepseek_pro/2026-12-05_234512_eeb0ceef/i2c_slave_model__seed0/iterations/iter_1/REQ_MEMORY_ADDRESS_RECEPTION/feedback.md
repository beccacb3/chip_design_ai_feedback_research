### Requirement Group `[REQ_MEMORY_ADDRESS_RECEPTION]`
Requirement: In write operations, after the slave acknowledgment, the module receives
an 8-bit memory address. When the byte is complete, it stores the address,
transitions to gma_ack, and drives SDA low to acknowledge if the address
is within the valid memory range (0-15), otherwise it does not acknowledge.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:96: error: functions cannot have delay statements.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:97: error: functions cannot have delay statements.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:99: error: functions cannot have delay statements.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:101: error: functions cannot have delay statements.
4 error(s) during elaboration.
