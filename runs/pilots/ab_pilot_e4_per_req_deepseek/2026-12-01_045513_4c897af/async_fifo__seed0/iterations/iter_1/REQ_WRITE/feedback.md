### Requirement Group `[REQ_WRITE]`
Requirement: A legal enabled write stores data and advances the write pointer; disabled writes retain the pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: write_zero
Test: write_nonzero
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE.sv:94: FAIL: [REQ_WRITE] Write attempted when full
       Time: 116000 Scope: tb_REQ_WRITE.do_write
