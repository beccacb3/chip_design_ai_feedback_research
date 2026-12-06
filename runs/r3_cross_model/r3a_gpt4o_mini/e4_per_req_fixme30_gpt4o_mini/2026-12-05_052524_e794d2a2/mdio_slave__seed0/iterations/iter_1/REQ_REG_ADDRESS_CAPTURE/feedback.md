### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:70: FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift failed
       Time: 40000 Scope: tb_REQ_REG_ADDRESS_CAPTURE.reg_addr_shift
