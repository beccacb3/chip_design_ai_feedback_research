### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, the module must initialize all internal pipeline registers,
control signals, and the output to their default zero states. This ensures a clean starting
state for subsequent operations.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [94, 101, 294, 295, 296, 307, 314], uncovered lines: [])
- Requirement functional coverage: 67% (hit scenarios: ['reset_asserted', 'reset_without_enable'], missed scenarios: ['reset_with_enable'])

Update the testbench to thoroughly test and verify `[REQ_RESET]` while keeping all other passing requirement groups intact.
