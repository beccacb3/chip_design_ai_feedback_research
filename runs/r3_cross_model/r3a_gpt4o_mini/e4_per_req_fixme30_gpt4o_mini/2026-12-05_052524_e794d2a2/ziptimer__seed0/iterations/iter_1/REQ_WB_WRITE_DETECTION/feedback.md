### Requirement Group `[REQ_WB_WRITE_DETECTION]`
Requirement: Detects a Wishbone write operation when cycle, strobe, and write-enable are all asserted.
This write indication gates all configuration updates and timer value loads.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [16], uncovered lines: [])
- Requirement functional coverage: 50% (hit scenarios: ['wb_write_asserted'], missed scenarios: ['wb_write_deasserted'])

Update the testbench to thoroughly test and verify `[REQ_WB_WRITE_DETECTION]` while keeping all other passing requirement groups intact.
