### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:26: error: Unresolved net/uwire mdio cannot have multiple drivers.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:26: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:26:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
