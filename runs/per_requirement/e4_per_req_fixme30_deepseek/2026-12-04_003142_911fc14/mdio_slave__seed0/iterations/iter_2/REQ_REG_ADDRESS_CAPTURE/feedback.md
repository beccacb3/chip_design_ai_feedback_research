### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:90: FAIL: [REQ_REG_ADDRESS_CAPTURE] non_matching_phy: reg_addr mismatch. Expected 0, got 1
       Time: 7106000 Scope: tb_REQ_REG_ADDRESS_CAPTURE.send_mdio_frame
