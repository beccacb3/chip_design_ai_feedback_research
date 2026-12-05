### Requirement Group `[REQ_SCAN_CAPTURE]`
Requirement: On posedge clk when rst=0 and se=1, q captures scan input si and drives so=q.
- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [17, 18], uncovered lines: [])
- Requirement functional coverage: 33% (hit scenarios: ['scan_zero'], missed scenarios: ['scan_nonzero', 'scan_distinct_inputs'])

Update the testbench to thoroughly test and verify `[REQ_SCAN_CAPTURE]` while keeping all other passing requirement groups intact.
