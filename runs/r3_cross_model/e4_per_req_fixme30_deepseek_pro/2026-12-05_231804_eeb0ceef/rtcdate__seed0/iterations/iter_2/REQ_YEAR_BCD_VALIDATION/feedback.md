### Requirement Group `[REQ_YEAR_BCD_VALIDATION]`
Requirement: The year register is validated on every clock cycle. If any BCD digit (ones, tens, or hundreds) is greater than 9, that digit is reset to 0.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [84, 86, 88], uncovered lines: [])
- Requirement functional coverage: 67% (hit scenarios: ['year_ones_invalid', 'year_hundreds_invalid'], missed scenarios: ['year_tens_invalid'])

Update the testbench to thoroughly test and verify `[REQ_YEAR_BCD_VALIDATION]` while keeping all other passing requirement groups intact.
