### Requirement Group `[REQ_CLOCK_DOMAIN_SYNC]`
Requirement: Synchronize Gray-coded pointers across the two clock domains and convert them back to binary.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CLOCK_DOMAIN_SYNC tests...
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DOMAIN_SYNC.sv:117: FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Expected 0xBB, got 0xxx
       Time: 560000 Scope: tb_REQ_CLOCK_DOMAIN_SYNC.check_read_pointer_pending
