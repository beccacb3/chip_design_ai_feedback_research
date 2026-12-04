### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.

- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [1108, 1109])
- Requirement functional coverage: 0% (hit scenarios: [], missed scenarios: ['multiply_operation', 'write_prodh', 'write_prodl', 'multiply_zero_operand', 'multiply_nonzero_operands', 'multiply_maximum_operands'])

Update the testbench to thoroughly test and verify `[REQ_MULTIPLY]` while keeping all other passing requirement groups intact.
