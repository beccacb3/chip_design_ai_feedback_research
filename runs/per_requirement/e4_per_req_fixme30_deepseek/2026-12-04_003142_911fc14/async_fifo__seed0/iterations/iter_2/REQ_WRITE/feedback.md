### Requirement Group `[REQ_WRITE]`
Requirement: A legal enabled write stores data and advances the write pointer; disabled writes retain the pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_zero...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE.sv:90: FAIL: [REQ_WRITE] Write count mismatch after write enable. Expected 0, got 1
       Time: 120000 Scope: tb_REQ_WRITE.check_write
