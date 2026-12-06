### Requirement Group `[REQ_READ]`
Requirement: Legal enabled reads retrieve stored data in FIFO order and advance the read pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: read_enabled
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_READ.sv:88: FAIL: [REQ_READ] Write attempted when full
       Time: 116000 Scope: tb_REQ_READ.write_fifo
