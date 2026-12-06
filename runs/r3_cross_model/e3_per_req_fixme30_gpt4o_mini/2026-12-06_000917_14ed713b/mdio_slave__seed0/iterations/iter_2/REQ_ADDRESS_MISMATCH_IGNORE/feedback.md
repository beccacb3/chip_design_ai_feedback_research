### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:58: warning: task definition for "test_phy_addr_mismatch_during_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:83: warning: task definition for "test_phy_addr_mismatch_during_write" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:21: error: reg mdio; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:21: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:21:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
