### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [17, 18, 19, 20, 21, 22, 23], uncovered lines: [])
- Requirement functional coverage: 67% (hit scenarios: ['disabled_with_bitval_zero', 'disabled_with_bitval_one'], missed scenarios: ['disabled_with_nonzero_crc'])

Update the testbench to thoroughly test and verify `[REQ_ENABLE_GATING]` while keeping all other passing requirement groups intact.
