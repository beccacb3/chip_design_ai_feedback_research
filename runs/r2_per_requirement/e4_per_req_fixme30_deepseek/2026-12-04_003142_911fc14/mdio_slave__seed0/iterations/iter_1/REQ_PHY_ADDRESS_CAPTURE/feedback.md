### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:53: warning: task definition for "send_preamble" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:63: warning: task definition for "send_start" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:117: warning: task definition for "release_mdio" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:127: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:164: warning: task definition for "test_phy_addr_shift" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:189: warning: task definition for "test_phy_addr_shift_zero" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:213: warning: task definition for "test_phy_addr_capture_start" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:237: warning: task definition for "test_read_address_mismatch" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:259: warning: task definition for "test_read_address_match" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:283: warning: task definition for "test_write_address_mismatch" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:305: warning: task definition for "test_write_address_match" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:329: warning: task definition for "test_write_phy_capture_start" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:26: error: Unresolved net/uwire mdio cannot have multiple drivers.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:26: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:26:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
