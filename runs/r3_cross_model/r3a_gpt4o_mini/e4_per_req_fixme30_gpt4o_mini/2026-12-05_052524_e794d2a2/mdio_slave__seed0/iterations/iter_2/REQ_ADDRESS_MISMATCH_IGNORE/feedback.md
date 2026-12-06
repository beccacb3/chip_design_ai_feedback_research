### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.

- Group simulation status: FAIL
- Assertion failures for [REQ_ADDRESS_MISMATCH_IGNORE]: ['PASS: [REQ_ADDRESS_MISMATCH_IGNORE]']
- Requirement RTL code coverage: 50% (covered lines: [154, 221, 274], uncovered lines: [158, 217, 270])
- Requirement functional coverage: 0% (hit scenarios: [], missed scenarios: ['phy_addr_mismatch_during_read', 'phy_addr_mismatch_during_write'])

Update the testbench to thoroughly test and verify `[REQ_ADDRESS_MISMATCH_IGNORE]` while keeping all other passing requirement groups intact.
