### Requirement Group `[REQ_READ_DATA_SHIFT_OUT]`
Requirement: In read operations, the module shifts out the data from mem_do on each
SCL cycle. When the byte is complete, it transitions to data_ack and
acknowledges if the memory address is still within the valid range.
The memory address is incremented after each byte.

- Group simulation status: NOT EXERCISED

Update the testbench to thoroughly test and verify `[REQ_READ_DATA_SHIFT_OUT]` while keeping all other passing requirement groups intact.
