### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_reg_addr_shift...
test_reg_addr_shift PASSED
Running test_reg_addr_shift_zero...
test_reg_addr_shift_zero PASSED
Running test_reg_addr_capture_start...
test_reg_addr_capture_start PASSED
Running test_write_reg_addr_capture_start...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:263: FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted when expected
       Time: 3435000 Scope: tb_REQ_REG_ADDRESS_CAPTURE.test_write_reg_addr_capture_start
