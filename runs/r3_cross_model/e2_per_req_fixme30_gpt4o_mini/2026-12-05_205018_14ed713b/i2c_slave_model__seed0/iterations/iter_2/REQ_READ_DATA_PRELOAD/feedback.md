### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:32: warning: task definition for "start_condition_task" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:42: warning: task definition for "stop_condition_task" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:10: error: reg sda; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:10: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:10:      : Port 2 (sda) of i2c_slave_model is connected to sda
2 error(s) during elaboration.
