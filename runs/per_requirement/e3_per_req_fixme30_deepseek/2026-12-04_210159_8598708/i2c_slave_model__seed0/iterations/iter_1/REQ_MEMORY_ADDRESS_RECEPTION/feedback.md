### Requirement Group `[REQ_MEMORY_ADDRESS_RECEPTION]`
Requirement: In write operations, after the slave acknowledgment, the module receives
an 8-bit memory address. When the byte is complete, it stores the address,
transitions to gma_ack, and drives SDA low to acknowledge if the address
is within the valid memory range (0-15), otherwise it does not acknowledge.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:30: warning: task definition for "init_bus" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:37: warning: task definition for "start_cond" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:47: warning: task definition for "stop_cond" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:107: warning: task definition for "master_ack" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:123: warning: task definition for "master_nack" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:198: warning: task definition for "test_implemented_memory_address" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:224: warning: task definition for "test_acknowledged_out_of_range_address" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:250: warning: task definition for "test_rejected_address" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:276: warning: task definition for "test_boundary_addresses" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:311: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:311: error: Syntax error in task arguments.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:302: warning: task definition for "test_multiple_addresses" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:329: warning: task definition for "test_read_out_of_range" has an empty port declaration list!
