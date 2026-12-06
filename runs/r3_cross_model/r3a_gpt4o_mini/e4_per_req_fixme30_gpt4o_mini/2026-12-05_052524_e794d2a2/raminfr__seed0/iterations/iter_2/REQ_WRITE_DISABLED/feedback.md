### Requirement Group `[REQ_WRITE_DISABLED]`
Requirement: When the write enable signal 'we' is low, no data is written to the memory, and the memory content remains unchanged.
- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [20])
- Requirement functional coverage: 100% (hit scenarios: ['disabled_zero_data', 'disabled_nonzero_data'], missed scenarios: [])

Update the testbench to thoroughly test and verify `[REQ_WRITE_DISABLED]` while keeping all other passing requirement groups intact.
