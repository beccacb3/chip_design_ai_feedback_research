### Requirement Group `[REQ_NORMAL_CAPTURE]`
Requirement: On posedge clk when rst=0 and se=0, q captures din and drives so=q.
- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [17, 18], uncovered lines: [])
- Requirement functional coverage: 33% (hit scenarios: ['normal_zero'], missed scenarios: ['normal_nonzero', 'normal_distinct_inputs'])

Update the testbench to thoroughly test and verify `[REQ_NORMAL_CAPTURE]` while keeping all other passing requirement groups intact.
