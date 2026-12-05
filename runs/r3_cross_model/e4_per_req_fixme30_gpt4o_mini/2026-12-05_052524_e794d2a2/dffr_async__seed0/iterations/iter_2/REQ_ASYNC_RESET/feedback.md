### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: Active-high asynchronous reset (rst=1) immediately clears q and so to 0.
- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [17, 18], uncovered lines: [])
- Requirement functional coverage: 75% (hit scenarios: ['reset_clock_low', 'reset_normal_mode', 'reset_scan_mode'], missed scenarios: ['reset_clock_high'])

Update the testbench to thoroughly test and verify `[REQ_ASYNC_RESET]` while keeping all other passing requirement groups intact.
