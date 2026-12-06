### Requirement Group `[REQ_PHY_ADDRESS_CAPTURE]`
Requirement: During the address phase, the module must shift in the 5-bit physical address from the MDIO line. The address is 
captured bit-by-bit into the phy_add shift register. The captured address is then compared against the dev_addr input 
to determine if the frame is intended for this slave. The phy_add_ok signal indicates a match.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: phy_addr_shift
  phy_addr_shift PASSED
Test: phy_addr_shift_zero
  phy_addr_shift_zero PASSED
Test: phy_addr_capture_start
  phy_addr_capture_start PASSED
Test: read_address_mismatch
  read_address_mismatch PASSED
Test: read_address_match
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PHY_ADDRESS_CAPTURE.sv:304: FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match: Read data mismatch. Expected 16'habcd, got 16'h0000
       Time: 2750000 Scope: tb_REQ_PHY_ADDRESS_CAPTURE.$unm_blk_81
