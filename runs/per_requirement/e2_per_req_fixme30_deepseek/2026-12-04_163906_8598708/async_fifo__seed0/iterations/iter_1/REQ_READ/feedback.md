### Requirement Group `[REQ_READ]`
Requirement: Legal enabled reads retrieve stored data in FIFO order and advance the read pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_READ tests...
Testing read_enabled...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_READ.sv:110: FAIL: [REQ_READ] Read data mismatch: expected 11, got 22
       Time: 120000 Scope: tb_REQ_READ.read_fifo
