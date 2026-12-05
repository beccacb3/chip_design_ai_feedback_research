### Requirement Group `[REQ_READ_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the read reset is asserted, the read domain synchronization
registers (rd_gray_reg, wr_gray_meta, wr_gray_sync) must be cleared to zero. When clock crossing is enabled, the read domain synchronization registers must be updated
on the read clock: rd_gray_reg captures the current read Gray code, and the write Gray code
is passed through the two-stage synchronizer.
- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [110, 111, 112, 115, 116, 117], uncovered lines: [])
- Requirement functional coverage: 33% (hit scenarios: ['read_domain_reset'], missed scenarios: ['write_pointer_crossing', 'write_pointer_settled'])

Update the testbench to thoroughly test and verify `[REQ_READ_DOMAIN_CDC]` while keeping all other passing requirement groups intact.
