### Requirement Group `[REQ_READ_CONTROL]`
Requirement: When the read reset is asserted (active low), the read pointer must be cleared to zero.
This ensures the FIFO read side starts from a known state. The read pointer must be updated to the next read pointer value on the rising edge of the read clock.
The next read pointer is determined combinationally based on read enable and FIFO non-empty condition. The next read pointer defaults to the current read pointer when read enable is not asserted
or when the FIFO is empty. This prevents unintended read pointer advancement. When read enable is asserted and the FIFO is not empty, the next read pointer must be the current
read pointer incremented by one. This advances the read position for the next read operation. When early read is disabled, the memory read address must be driven by the current read pointer,
providing the address for the current read operation. When early read is disabled, the memory read enable must be driven directly by the read enable
signal, controlling when reads occur.
- Group simulation status: PASS
- Requirement RTL code coverage: 67% (covered lines: [75, 83, 152, 153], uncovered lines: [77, 86])
- Requirement functional coverage: 20% (hit scenarios: ['read_reset'], missed scenarios: ['accepted_read', 'empty_read_request', 'read_disabled', 'read_pointer_wrap'])

Update the testbench to thoroughly test and verify `[REQ_READ_CONTROL]` while keeping all other passing requirement groups intact.
