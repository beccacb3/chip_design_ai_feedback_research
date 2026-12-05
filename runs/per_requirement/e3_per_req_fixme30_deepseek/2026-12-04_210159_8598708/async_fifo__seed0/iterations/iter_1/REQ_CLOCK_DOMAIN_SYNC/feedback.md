### Requirement Group `[REQ_CLOCK_DOMAIN_SYNC]`
Requirement: Synchronize Gray-coded pointers across the two clock domains and convert them back to binary.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CLOCK_DOMAIN_SYNC tests...
Testing read_pointer_pending scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DOMAIN_SYNC.sv:118: FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xBB got 0xcc
       Time: 532000 Scope: tb_REQ_CLOCK_DOMAIN_SYNC.test_read_pointer_pending
