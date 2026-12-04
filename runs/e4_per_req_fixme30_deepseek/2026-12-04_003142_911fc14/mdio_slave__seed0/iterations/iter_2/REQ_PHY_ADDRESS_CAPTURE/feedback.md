### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: phy_addr_shift
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:154: FAIL: [REQ_PHY_ADDRESS_CAPTURE] Expected write match, reg_write=0
       Time: 726000 Scope: tb_REQ_PHY_ADDRESS_CAPTURE.check_phy_match
