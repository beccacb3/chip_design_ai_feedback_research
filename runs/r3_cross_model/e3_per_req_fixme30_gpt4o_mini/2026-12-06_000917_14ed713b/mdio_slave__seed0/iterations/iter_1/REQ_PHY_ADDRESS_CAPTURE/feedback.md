### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:49: warning: task definition for "perform_phy_address_capture_tests" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:62: warning: task definition for "phy_addr_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:71: warning: task definition for "phy_addr_shift_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:80: warning: task definition for "phy_addr_capture_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:89: warning: task definition for "read_address_mismatch" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:99: warning: task definition for "read_address_match" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:109: warning: task definition for "write_address_mismatch" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:119: warning: task definition for "write_address_match" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:129: warning: task definition for "write_phy_capture_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:142: error: mdio is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:145: error: mdio is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.drive_mdio.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:16:      : mdio is declared here as wire.
2 error(s) during elaboration.
