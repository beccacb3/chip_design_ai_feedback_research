### Requirement Group `[REQ_BRANCH_SKIP]`
Requirement: The core evaluates branch conditions and skip conditions. Branch conditions are based on the status flags. Skip conditions are based on the result of the operation (zero, non-zero, carry) or the branch condition. The skip flag rNSKP controls whether the next instruction is executed or skipped.

- Group simulation status: PASS
- Requirement RTL code coverage: 22% (covered lines: [783, 1171], uncovered lines: [784, 785, 786, 787, 788, 789, 790])

Update the testbench to thoroughly test and verify `[REQ_BRANCH_SKIP]` while keeping all other passing requirement groups intact.
