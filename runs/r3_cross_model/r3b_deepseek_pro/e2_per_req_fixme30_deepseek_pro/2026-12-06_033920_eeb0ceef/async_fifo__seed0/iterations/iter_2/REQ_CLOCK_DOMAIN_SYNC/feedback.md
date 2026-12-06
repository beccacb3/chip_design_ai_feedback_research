### Requirement Group `[REQ_CLOCK_DOMAIN_SYNC]`
Requirement: Synchronize Gray-coded pointers across the two clock domains and convert them back to binary.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Reset state verified.
Test: read_pointer_pending
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_DOMAIN_SYNC.sv:269: FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch at index 0. Expected 1, got 2
       Time: 228000 Scope: tb_REQ_CLOCK_DOMAIN_SYNC.$unm_blk_47
