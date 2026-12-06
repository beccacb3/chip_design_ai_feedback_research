### Requirement Group `[REQ_EXPONENT_ALIGNMENT]`
Requirement: When enabled, the module computes the exponent difference between the
larger and smaller operands, adjusting for the case where the larger
operand is normalized and the smaller is denormalized. This difference
determines the amount by which the smaller operand's mantissa must be
shifted right to align it with the larger operand's mantissa.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [98], uncovered lines: [])
- Requirement functional coverage: 67% (hit scenarios: ['normal_exponent_difference', 'equal_exponents'], missed scenarios: ['large_norm_small_denorm_difference'])

Update the testbench to thoroughly test and verify `[REQ_EXPONENT_ALIGNMENT]` while keeping all other passing requirement groups intact.
