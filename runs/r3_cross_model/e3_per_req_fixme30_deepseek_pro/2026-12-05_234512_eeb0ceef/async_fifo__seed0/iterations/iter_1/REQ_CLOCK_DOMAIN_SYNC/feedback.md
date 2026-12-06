### Requirement Group `[REQ_CLOCK_DOMAIN_SYNC]`
Requirement: Synchronize Gray-coded pointers across the two clock domains and convert them back to binary.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================================
INFO: Starting REQ_CLOCK_DOMAIN_SYNC testbench
============================================================
INFO: [REQ_CLOCK_DOMAIN_SYNC] Starting pointer synchronization test...
INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: read_pointer_pending
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DOMAIN_SYNC.sv:234: FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aempty flag mismatch. Expected: 1, Got: 0
       Time: 407687 Scope: tb_REQ_CLOCK_DOMAIN_SYNC.check_flags
