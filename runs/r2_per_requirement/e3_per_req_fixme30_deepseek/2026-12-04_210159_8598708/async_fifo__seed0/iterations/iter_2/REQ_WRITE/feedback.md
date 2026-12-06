### Requirement Group `[REQ_WRITE]`
Requirement: A legal enabled write stores data and advances the write pointer; disabled writes retain the pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_zero...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE.sv:108: FAIL: [REQ_WRITE] write_zero: Expected 00, got xx
       Time: 148000 Scope: tb_REQ_WRITE.read_and_check
