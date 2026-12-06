### Requirement Group `[REQ_BANK_ACTIVATE]`
Requirement: An activate command selects a bank via the bank address and latches the row address for
that bank. The bank transitions from precharged to active state, and timing checkpoints
for RAS and RCD are recorded. Activation is only valid when the target bank is precharged.
This requirement verifies that the correct bank state and row address are updated for
each of the four banks.

- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [218, 219, 220, 227, 228, 229, 236, 237, 238, 245, 246, 247])

Update the testbench to thoroughly test and verify `[REQ_BANK_ACTIVATE]` while keeping all other passing requirement groups intact.
