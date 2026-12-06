### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.

- Group simulation status: PASS
- Requirement RTL code coverage: 50% (covered lines: [293, 300, 307, 314], uncovered lines: [277, 278, 279, 280])

Update the testbench to thoroughly test and verify `[REQ_PRECHARGE]` while keeping all other passing requirement groups intact.
