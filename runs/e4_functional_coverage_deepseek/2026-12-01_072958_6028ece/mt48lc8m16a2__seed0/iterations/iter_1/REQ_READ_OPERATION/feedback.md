### Requirement Group `[REQ_READ_OPERATION]`
Requirement: A read command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address, and the CAS latency determines the pipeline
stage. When the read command reaches the head of the pipeline, the data from the
addressed memory location is read and driven onto the DQ bus after the access time.
Data masking via DQM can inhibit output on individual byte lanes. This requirement
verifies that read commands are correctly pipelined and that data is read from the
correct bank and column.

- Group simulation status: PASS
- Requirement RTL code coverage: 77% (covered lines: [374, 376, 377, 502, 503, 504, 506, 508, 510, 512, 514, 516, 554, 555, 556, 557, 560], uncovered lines: [372, 380, 382, 384, 385])
- Requirement functional coverage: 92% (hit scenarios: ['read_command_cas_latency_3', 'read_command_cas_latency_2', 'read_bank0', 'read_bank1', 'read_bank2', 'read_bank3', 'read_transfer_bank0', 'read_transfer_bank1', 'read_transfer_bank2', 'read_transfer_bank3', 'read_without_auto_precharge'], missed scenarios: ['read_with_auto_precharge'])

Update the testbench to thoroughly test and verify `[REQ_READ_OPERATION]` while keeping all other passing requirement groups intact.
