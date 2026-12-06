### Requirement Group `[REQ_EMPTY_FLAG]`
Requirement: The empty flag must be asserted when the write pointer equals the read
pointer and the gray bit is not set. This indicates that the FIFO is empty
and contains no data to read. The gray bit is cleared on read operations,
which can transition the FIFO to the empty state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_EMPTY_FLAG.sv:115: FAIL: [REQ_EMPTY_FLAG] fifo_is_empty_read_data: read data mismatch. DUT=xx, Expected=a5
       Time: 96000 Scope: tb_REQ_EMPTY_FLAG.check_read_data
