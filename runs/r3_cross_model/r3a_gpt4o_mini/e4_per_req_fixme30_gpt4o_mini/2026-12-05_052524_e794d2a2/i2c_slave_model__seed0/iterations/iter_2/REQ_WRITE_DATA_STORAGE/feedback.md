### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.

- Group simulation status: PASS
- Requirement RTL code coverage: 0% (covered lines: [], uncovered lines: [131, 132, 142])
- Requirement functional coverage: 0% (hit scenarios: [], missed scenarios: ['write_data_complete', 'write_data_in_progress'])

Update the testbench to thoroughly test and verify `[REQ_WRITE_DATA_STORAGE]` while keeping all other passing requirement groups intact.
