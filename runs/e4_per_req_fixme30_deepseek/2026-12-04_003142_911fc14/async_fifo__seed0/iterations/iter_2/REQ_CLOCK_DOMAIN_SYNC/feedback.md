### Requirement Group `[REQ_CLOCK_DOMAIN_SYNC]`
Requirement: Synchronize Gray-coded pointers across the two clock domains and convert them back to binary.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing read_pointer_pending scenario...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_DOMAIN_SYNC.sv:144: FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Read data mismatch, expected 0xAA, got 0xbb
       Time: 120000 Scope: tb_REQ_CLOCK_DOMAIN_SYNC.$unm_blk_47
