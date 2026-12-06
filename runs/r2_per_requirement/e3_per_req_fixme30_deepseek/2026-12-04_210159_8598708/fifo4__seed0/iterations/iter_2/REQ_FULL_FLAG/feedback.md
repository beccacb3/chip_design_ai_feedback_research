### Requirement Group `[REQ_FULL_FLAG]`
Requirement: The full flag must be asserted when the write pointer equals the read
pointer and the gray bit is set. This indicates that the FIFO is full and
cannot accept any more writes. The gray bit is set when a write operation
would bring the write pointer to equal the read pointer, indicating a
transition to the full state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: fifo_is_full - Fill FIFO and check full flag
Test 2: fifo_full_with_write_attempt - Attempt write when full
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_FULL_FLAG.sv:80: FAIL: [REQ_FULL_FLAG] After write attempt when full - should remain full: full = 0, expected 1
       Time: 146000 Scope: tb_REQ_FULL_FLAG.check_full
