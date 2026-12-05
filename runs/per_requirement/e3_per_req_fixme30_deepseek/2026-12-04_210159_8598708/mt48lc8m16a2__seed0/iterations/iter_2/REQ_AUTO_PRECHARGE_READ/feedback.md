### Requirement Group `[REQ_AUTO_PRECHARGE_READ]`
Requirement: When a read command with auto-precharge is issued, the bank is automatically precharged
after the read burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the read burst.

- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [414, 415, 417, 430, 431, 432, 433, 434, 435, 446, 447, 448, 449, 450, 451, 462, 463, 464, 465, 466, 467, 478, 479, 480, 481, 482, 483])

Update the testbench to thoroughly test and verify `[REQ_AUTO_PRECHARGE_READ]` while keeping all other passing requirement groups intact.
