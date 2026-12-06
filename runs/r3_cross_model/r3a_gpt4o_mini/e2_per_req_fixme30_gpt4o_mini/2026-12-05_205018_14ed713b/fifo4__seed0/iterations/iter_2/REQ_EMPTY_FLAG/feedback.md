### Requirement Group `[REQ_EMPTY_FLAG]`
Requirement: The empty flag must be asserted when the write pointer equals the read
pointer and the gray bit is not set. This indicates that the FIFO is empty
and contains no data to read. The gray bit is cleared on read operations,
which can transition the FIFO to the empty state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_EMPTY_FLAG.sv:108: FAIL: [REQ_EMPTY_FLAG] FIFO should be full after 4 writes
       Time: 120000 Scope: tb_REQ_EMPTY_FLAG
