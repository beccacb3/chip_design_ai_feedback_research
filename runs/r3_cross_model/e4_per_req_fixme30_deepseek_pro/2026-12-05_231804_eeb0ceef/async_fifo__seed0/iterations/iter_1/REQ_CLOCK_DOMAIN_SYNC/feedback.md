### Requirement Group `[REQ_CLOCK_DOMAIN_SYNC]`
Requirement: Synchronize Gray-coded pointers across the two clock domains and convert them back to binary.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CLOCK_DOMAIN_SYNC tests...
Test: read_pointer_pending
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DOMAIN_SYNC.sv:221: FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Data mismatch. Expected a0, got a1
       Time: 444000 Scope: tb_REQ_CLOCK_DOMAIN_SYNC.$unm_blk_49
