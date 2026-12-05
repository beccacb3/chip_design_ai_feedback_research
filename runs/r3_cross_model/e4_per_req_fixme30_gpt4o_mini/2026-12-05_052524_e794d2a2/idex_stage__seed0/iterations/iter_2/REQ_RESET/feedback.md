### Requirement Group `[REQ_RESET]`
Requirement: When reset is asserted, all pipeline registers and outputs must be cleared to their
default zero values, regardless of stall or flush conditions. This ensures the
pipeline stage is in a known state after reset.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116], uncovered lines: [])
- Requirement functional coverage: 67% (hit scenarios: ['reset_active', 'reset_with_flush'], missed scenarios: ['reset_with_stall'])

Update the testbench to thoroughly test and verify `[REQ_RESET]` while keeping all other passing requirement groups intact.
