### Requirement Group `[REQ_EMPTY_FLAG]`
Requirement: The empty flag must be asserted when the write pointer equals the read
pointer and the gray bit is not set. This indicates that the FIFO is empty
and contains no data to read. The gray bit is cleared on read operations,
which can transition the FIFO to the empty state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_EMPTY_FLAG.sv:74: FAIL: [REQ_EMPTY_FLAG] fifo_empty_with_read_attempt - still empty after read attempt - empty=0, expected=1
       Time: 110000 Scope: tb_REQ_EMPTY_FLAG.check_empty
