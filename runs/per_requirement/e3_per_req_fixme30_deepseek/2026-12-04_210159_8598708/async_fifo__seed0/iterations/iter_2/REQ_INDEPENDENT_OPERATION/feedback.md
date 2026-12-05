### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INDEPENDENT_OPERATION tests
Test 1: Write only operation
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:144: FAIL: [REQ_INDEPENDENT_OPERATION] FIFO still empty after write
       Time: 37000 Scope: tb_REQ_INDEPENDENT_OPERATION.test_write_only
