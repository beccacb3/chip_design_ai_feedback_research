### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [68, 72, 114, 217, 221, 326, 330], uncovered lines: [])
- Requirement functional coverage: 90% (hit scenarios: ['reg_addr_shift', 'reg_addr_shift_zero', 'reg_addr_capture_start', 'write_reg_addr_capture_start', 'read_register_minimum', 'read_register_maximum', 'write_register_minimum', 'write_register_intermediate', 'write_register_maximum'], missed scenarios: ['read_register_intermediate'])

Update the testbench to thoroughly test and verify `[REQ_REG_ADDRESS_CAPTURE]` while keeping all other passing requirement groups intact.
