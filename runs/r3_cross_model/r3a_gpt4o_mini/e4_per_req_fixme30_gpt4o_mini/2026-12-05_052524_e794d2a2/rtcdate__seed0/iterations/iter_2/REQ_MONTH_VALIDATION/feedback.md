### Requirement Group `[REQ_MONTH_VALIDATION]`
Requirement: The month register is validated on every clock cycle. If the month value is 0, greater than 12, or has a BCD ones digit greater than 9, the month is reset to 1.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [67], uncovered lines: [])
- Requirement functional coverage: 33% (hit scenarios: ['month_zero'], missed scenarios: ['month_overflow', 'month_bcd_invalid'])

Update the testbench to thoroughly test and verify `[REQ_MONTH_VALIDATION]` while keeping all other passing requirement groups intact.
