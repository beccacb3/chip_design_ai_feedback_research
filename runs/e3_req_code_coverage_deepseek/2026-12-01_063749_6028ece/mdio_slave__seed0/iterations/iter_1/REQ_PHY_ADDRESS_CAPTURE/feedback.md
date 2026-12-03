### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.

- Group simulation status: PASS
- Requirement RTL code coverage: 86% (covered lines: [60, 64, 104, 211, 315, 319], uncovered lines: [207])

Update the testbench to thoroughly test and verify `[REQ_PHY_ADDRESS_CAPTURE]` while keeping all other passing requirement groups intact.
