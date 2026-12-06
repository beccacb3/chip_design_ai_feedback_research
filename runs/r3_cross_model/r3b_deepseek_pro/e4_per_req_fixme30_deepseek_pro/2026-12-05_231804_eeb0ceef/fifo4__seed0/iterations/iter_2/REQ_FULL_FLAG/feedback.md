### Requirement Group `[REQ_FULL_FLAG]`
Requirement: The full flag must be asserted when the write pointer equals the read
pointer and the gray bit is set. This indicates that the FIFO is full and
cannot accept any more writes. The gray bit is set when a write operation
would bring the write pointer to equal the read pointer, indicating a
transition to the full state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Fill FIFO and verify full flag assertion
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_FULL_FLAG.sv:145: FAIL: [REQ_FULL_FLAG] Full flag mismatch. DUT full=0, Expected full=1
       Time: 170000 Scope: tb_REQ_FULL_FLAG.check_full_flag
