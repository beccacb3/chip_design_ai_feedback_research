### Requirement Group `[REQ_LOAD_AND_START]`
Requirement: When DAV is asserted and the module is not currently in a transfer (SS high), the load signal Ld is asserted. This causes the transmit data TD to be loaded into the output shift register OSR, the slave select SS to be asserted (low), and the read enable RdEn to capture the direction bit TD[8]. The bit counter is reset to 7.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:74: warning: task definition for "test_new_data_available" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:98: warning: task definition for "test_load_with_read_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:126: warning: task definition for "test_load_with_write_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:154: warning: task definition for "test_idle_without_data" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_LOAD_AND_START.sv:55: error: FWE Unable to assign to unresolved wires.
1 error(s) during elaboration.
