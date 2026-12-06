### Requirement Group `[REQ_WB_READ_DATA]`
Requirement: Provides the current timer value and auto-reload status on the Wishbone read data bus.
The most significant bit of the read data reflects the auto-reload configuration, and
the lower bits reflect the current timer value. When the bit width is less than the
full bus width, zero padding is inserted between the auto-reload bit and the timer value.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [68, 70], uncovered lines: [])
- Requirement functional coverage: 50% (hit scenarios: ['read_nonzero_timer', 'read_auto_reload_disabled'], missed scenarios: ['read_zero_timer', 'read_auto_reload_enabled'])

Update the testbench to thoroughly test and verify `[REQ_WB_READ_DATA]` while keeping all other passing requirement groups intact.
