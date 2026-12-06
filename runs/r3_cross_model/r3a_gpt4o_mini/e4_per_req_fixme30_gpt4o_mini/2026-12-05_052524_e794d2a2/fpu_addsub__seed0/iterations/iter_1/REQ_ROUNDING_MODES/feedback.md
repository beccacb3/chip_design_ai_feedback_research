### Requirement Group `[REQ_ROUNDING_MODES]`
Requirement: When the enable signal is asserted, the module must apply the rounding mode specified by the
rmode input. The supported modes are round-to-nearest-even (00), round-toward-zero (01),
round-toward-positive-infinity (10), and round-toward-negative-infinity (11). The rounding
logic must be applied to the sum or diff result based on the operation.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [206, 207, 208, 209, 210, 211, 212, 213, 214, 215, 216, 217, 219, 220, 222], uncovered lines: [])
- Requirement functional coverage: 22% (hit scenarios: ['round_nearest_mode', 'rounding_disabled'], missed scenarios: ['round_toward_zero_mode', 'round_posinf_mode', 'round_neginf_mode', 'round_nearest_trigger', 'round_posinf_trigger', 'round_neginf_trigger', 'rounding_enabled'])

Update the testbench to thoroughly test and verify `[REQ_ROUNDING_MODES]` while keeping all other passing requirement groups intact.
