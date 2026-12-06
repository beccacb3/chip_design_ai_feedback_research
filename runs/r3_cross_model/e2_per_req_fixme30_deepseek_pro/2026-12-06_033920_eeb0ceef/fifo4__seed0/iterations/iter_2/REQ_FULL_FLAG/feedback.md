### Requirement Group `[REQ_FULL_FLAG]`
Requirement: The full flag must be asserted when the write pointer equals the read
pointer and the gray bit is set. This indicates that the FIFO is full and
cannot accept any more writes. The gray bit is set when a write operation
would bring the write pointer to equal the read pointer, indicating a
transition to the full state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_FULL_FLAG.sv:89: FAIL: Test 5 - Full flag mismatch. Expected 1, got 0. Reason: After 4 writes, FIFO should be full (wp==rp, gb=1)
       Time: 210000 Scope: tb_REQ_FULL_FLAG.check_full
