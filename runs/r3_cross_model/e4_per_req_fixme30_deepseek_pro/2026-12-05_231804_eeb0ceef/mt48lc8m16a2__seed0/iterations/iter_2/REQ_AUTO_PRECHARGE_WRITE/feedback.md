### Requirement Group `[REQ_AUTO_PRECHARGE_WRITE]`
Requirement: When a write command with auto-precharge is issued, the bank is automatically precharged
after the write burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the write burst.

- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [414, 415, 419, 577, 578, 579, 581, 582, 583, 596, 597, 598, 600, 601, 602, 615, 616, 617, 619, 620, 621, 634, 635, 636, 638, 639, 640])
- Requirement functional coverage: 0% (hit scenarios: [], missed scenarios: ['write_auto_precharge_request_bank0', 'write_auto_precharge_pending_bank0', 'write_auto_precharge_request_bank1', 'write_auto_precharge_pending_bank1', 'write_auto_precharge_request_bank2', 'write_auto_precharge_pending_bank2', 'write_auto_precharge_request_bank3', 'write_auto_precharge_pending_bank3'])

Update the testbench to thoroughly test and verify `[REQ_AUTO_PRECHARGE_WRITE]` while keeping all other passing requirement groups intact.
