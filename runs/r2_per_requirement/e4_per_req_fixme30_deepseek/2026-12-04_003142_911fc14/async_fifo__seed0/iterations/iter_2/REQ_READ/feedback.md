### Requirement Group `[REQ_READ]`
Requirement: Legal enabled reads retrieve stored data in FIFO order and advance the read pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: read_disabled
Test 2: read_enabled
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:101: FAIL: [REQ_READ] Read attempted when empty
       Time: 260000 Scope: tb_REQ_READ.read_fifo
