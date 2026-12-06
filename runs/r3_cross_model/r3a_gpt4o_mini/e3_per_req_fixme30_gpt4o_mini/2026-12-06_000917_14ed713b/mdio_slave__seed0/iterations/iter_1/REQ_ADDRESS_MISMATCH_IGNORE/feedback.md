### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:58: warning: task definition for "test_phy_addr_mismatch_during_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:81: warning: task definition for "test_phy_addr_mismatch_during_write" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:110: error: mdio is not a valid l-value in tb_REQ_ADDRESS_MISMATCH_IGNORE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:116: error: mdio is not a valid l-value in tb_REQ_ADDRESS_MISMATCH_IGNORE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:122: error: mdio is not a valid l-value in tb_REQ_ADDRESS_MISMATCH_IGNORE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:127: error: mdio is not a valid l-value in tb_REQ_ADDRESS_MISMATCH_IGNORE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:133: error: mdio is not a valid l-value in tb_REQ_ADDRESS_MISMATCH_IGNORE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:139: error: mdio is not a valid l-value in tb_REQ_ADDRESS_MISMATCH_IGNORE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:15:      : mdio is declared here as wire.
6 error(s) during elaboration.
