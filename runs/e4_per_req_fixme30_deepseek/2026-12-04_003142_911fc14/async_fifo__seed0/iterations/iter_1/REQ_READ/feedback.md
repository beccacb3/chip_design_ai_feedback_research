### Requirement Group `[REQ_READ]`
Requirement: Legal enabled reads retrieve stored data in FIFO order and advance the read pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: read_disabled
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_READ.sv:123: FAIL: [REQ_READ] FIFO should not be empty
       Time: 126000 Scope: tb_REQ_READ.check_not_empty
