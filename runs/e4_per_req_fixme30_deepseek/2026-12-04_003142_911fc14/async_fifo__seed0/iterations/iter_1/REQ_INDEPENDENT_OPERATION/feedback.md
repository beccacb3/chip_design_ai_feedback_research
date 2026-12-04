### Requirement Group `[REQ_INDEPENDENT_OPERATION]`
Requirement: Support independent read and write operations across the two clock domains while respecting the full and empty conditions.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INDEPENDENT_OPERATION tests...
Testing write_only scenario...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_INDEPENDENT_OPERATION.sv:107: FAIL: [REQ_INDEPENDENT_OPERATION] empty signal mismatch: expected 0, got 1
       Time: 84000 Scope: tb_REQ_INDEPENDENT_OPERATION.check_empty
