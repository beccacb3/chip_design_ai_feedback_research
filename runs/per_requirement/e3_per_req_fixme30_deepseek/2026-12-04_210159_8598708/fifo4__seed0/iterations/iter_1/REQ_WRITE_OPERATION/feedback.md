### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When the write enable (we) is asserted and the FIFO is not full, the data
on din must be written to the memory location pointed to by the write
pointer (wp). The write pointer must then be incremented (wrapping around
due to its 2-bit width) to point to the next write location. The write
pointer increment is calculated as wp_p1 = wp + 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: write_when_empty
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:88: FAIL: [REQ_WRITE_OPERATION] Data mismatch at slot 0: expected a5, got xx
       Time: 60000 Scope: tb_REQ_WRITE_OPERATION.check_write
