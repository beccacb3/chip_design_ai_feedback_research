### Requirement Group `[REQ_ADDRESS_RECOGNITION]`
Requirement: After receiving a full byte (8 bits) in the shift register, the module
compares the upper 7 bits against the configured I2C address. A match
is indicated by my_adr. On a match, the FSM transitions to slave_ack,
captures the R/W bit, and drives SDA low to acknowledge.

- Group simulation status: PASS
- Requirement RTL code coverage: 40% (covered lines: [34, 35], uncovered lines: [82, 83, 84])

Update the testbench to thoroughly test and verify `[REQ_ADDRESS_RECOGNITION]` while keeping all other passing requirement groups intact.
