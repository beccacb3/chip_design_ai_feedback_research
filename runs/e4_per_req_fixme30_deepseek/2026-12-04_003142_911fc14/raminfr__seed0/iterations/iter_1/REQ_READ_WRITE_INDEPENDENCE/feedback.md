### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.
- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [20, 22], uncovered lines: [])
- Requirement functional coverage: 50% (hit scenarios: ['write_last_read_first'], missed scenarios: ['write_first_read_last'])

Update the testbench to thoroughly test and verify `[REQ_READ_WRITE_INDEPENDENCE]` while keeping all other passing requirement groups intact.
