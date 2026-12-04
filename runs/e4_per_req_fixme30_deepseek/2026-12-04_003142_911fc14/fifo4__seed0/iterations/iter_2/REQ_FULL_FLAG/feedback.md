### Requirement Group `[REQ_FULL_FLAG]`
Requirement: The full flag must be asserted when the write pointer equals the read
pointer and the gray bit is set. This indicates that the FIFO is full and
cannot accept any more writes. The gray bit is set when a write operation
would bring the write pointer to equal the read pointer, indicating a
transition to the full state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: fifo_is_full - Filling FIFO to full
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_FULL_FLAG.sv:82: FAIL: [REQ_FULL_FLAG] First read after full - data output mismatch. Expected: 11, Actual: 22
       Time: 120000 Scope: tb_REQ_FULL_FLAG.check_dout
