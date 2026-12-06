### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.

- Group simulation status: PASS
- Requirement RTL code coverage: 33% (covered lines: [765], uncovered lines: [215, 220])
- Requirement functional coverage: 0% (hit scenarios: [], missed scenarios: ['sleep_entered', 'sleep_state', 'wake_from_sleep_high', 'wake_from_sleep_low'])

Update the testbench to thoroughly test and verify `[REQ_SLEEP_MODE]` while keeping all other passing requirement groups intact.
