### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, all internal registers and output registers
of the fpu_sub module are cleared to zero, initializing the module to a known
state. This includes operand decomposition registers, comparison flags,
alignment registers, subtraction registers, normalization shift registers,
and final output registers.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78], uncovered lines: [])
- Requirement functional coverage: 50% (hit scenarios: ['reset_asserted'], missed scenarios: ['reset_asserted_with_enable'])

Update the testbench to thoroughly test and verify `[REQ_RESET]` while keeping all other passing requirement groups intact.
