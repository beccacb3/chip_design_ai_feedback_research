### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: reg_addr_shift
PASS: reg_addr_shift_zero
PASS: reg_addr_capture_start
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:146: FAIL: [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start: reg_write not asserted
       Time: 2830000 Scope: tb_REQ_REG_ADDRESS_CAPTURE.check_reg_write_asserted
