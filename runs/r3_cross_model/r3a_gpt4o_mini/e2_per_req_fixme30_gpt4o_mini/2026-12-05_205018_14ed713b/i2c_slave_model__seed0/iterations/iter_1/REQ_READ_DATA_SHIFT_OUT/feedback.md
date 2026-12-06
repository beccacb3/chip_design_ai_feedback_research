### Requirement Group `[REQ_READ_DATA_SHIFT_OUT]`
Requirement: In read operations, the module shifts out the data from mem_do on each
SCL cycle. When the byte is complete, it transitions to data_ack and
acknowledges if the memory address is still within the valid range.
The memory address is incremented after each byte.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:30: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:32: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:45: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:47: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:52: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:55: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:60: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:62: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:74: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:76: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:81: error: sda Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:83: error: sda Unable to assign to unresolved wires.
12 error(s) during elaboration.
