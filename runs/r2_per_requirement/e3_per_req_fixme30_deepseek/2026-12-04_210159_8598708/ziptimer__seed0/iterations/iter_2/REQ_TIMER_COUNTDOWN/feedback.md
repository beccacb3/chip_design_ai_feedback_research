### Requirement Group `[REQ_TIMER_COUNTDOWN]`
Requirement: Decrements the timer value by one each clock cycle when the timer is running, clock
enable is asserted, and no interrupt is pending. The decrement is implemented by adding
an all-ones vector, which is equivalent to subtracting one.

- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [51])

Update the testbench to thoroughly test and verify `[REQ_TIMER_COUNTDOWN]` while keeping all other passing requirement groups intact.
