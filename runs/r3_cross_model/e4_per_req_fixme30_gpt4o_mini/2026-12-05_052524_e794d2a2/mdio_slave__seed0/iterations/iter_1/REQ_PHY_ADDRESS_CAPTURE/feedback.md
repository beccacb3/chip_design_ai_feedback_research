### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:78: error: mdio is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.phy_addr_capture_start.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:66: error: mdio is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.phy_addr_shift.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:69: error: mdio is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.phy_addr_shift.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:121: error: mdio is not a valid l-value in tb_REQ_PHY_ADDRESS_CAPTURE.write_phy_capture_start.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:16:      : mdio is declared here as wire.
4 error(s) during elaboration.
