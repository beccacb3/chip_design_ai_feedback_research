### Requirement Group `[REQ_EMPTY_FLAG]`
Requirement: The empty flag must be asserted when the write pointer equals the read
pointer and the gray bit is not set. This indicates that the FIFO is empty
and contains no data to read. The gray bit is cleared on read operations,
which can transition the FIFO to the empty state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: fifo_is_empty - Check empty after reset
Test: fifo_is_empty - Write then read to empty
Test: fifo_is_empty - Fill then drain to empty
Test: fifo_empty_with_read_attempt - Read from empty FIFO
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_EMPTY_FLAG.sv:130: FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected 1, got 0 at time               296000
       Time: 296000 Scope: tb_REQ_EMPTY_FLAG.check_empty
