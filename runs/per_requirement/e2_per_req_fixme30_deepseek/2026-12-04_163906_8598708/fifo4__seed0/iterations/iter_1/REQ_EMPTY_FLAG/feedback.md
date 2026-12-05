### Requirement Group `[REQ_EMPTY_FLAG]`
Requirement: The empty flag must be asserted when the write pointer equals the read
pointer and the gray bit is not set. This indicates that the FIFO is empty
and contains no data to read. The gray bit is cleared on read operations,
which can transition the FIFO to the empty state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:90: FAIL: [REQ_EMPTY_FLAG] fifo_is_empty_after_clear - empty = 0, expected 1
       Time: 66000 Scope: tb_REQ_EMPTY_FLAG.check_empty
