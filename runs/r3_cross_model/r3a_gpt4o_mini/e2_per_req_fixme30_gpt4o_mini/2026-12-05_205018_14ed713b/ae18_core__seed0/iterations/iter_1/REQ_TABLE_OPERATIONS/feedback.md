### Requirement Group `[REQ_TABLE_OPERATIONS]`
Requirement: The core supports table read and write operations to instruction memory. Table operations can read or write bytes, with optional increment or decrement of the table pointer. The table pointer can be pre-incremented or post-incremented/decremented. The table latch holds the data being transferred.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:88: warning: task definition for "test_table_operations" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:197: error: dwb_dat_o is not a valid l-value in tb_REQ_TABLE_OPERATIONS.perform_table_write.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:223: error: dwb_dat_o is not a valid l-value in tb_REQ_TABLE_OPERATIONS.perform_table_write_dec.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:210: error: dwb_dat_o is not a valid l-value in tb_REQ_TABLE_OPERATIONS.perform_table_write_inc.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:236: error: dwb_dat_o is not a valid l-value in tb_REQ_TABLE_OPERATIONS.perform_table_write_pre.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:26:      : dwb_dat_o is declared here as wire.
4 error(s) during elaboration.
