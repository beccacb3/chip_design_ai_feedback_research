### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.

- Group simulation status: FAIL
- Assertion failures for [REQ_ADDRESS_RECOGNITION]: ['Test 8: [REQ_ADDRESS_RECOGNITION] address_mismatch']
- Requirement RTL code coverage: 100% (covered lines: [34, 35, 82, 83, 84], uncovered lines: [])
- Requirement functional coverage: 100% (hit scenarios: ['address_match_read', 'address_match_write', 'address_mismatch'], missed scenarios: [])

Update the testbench to thoroughly test and verify `[REQ_ADDRESS_RECOGNITION]` while keeping all other passing requirement groups intact.
