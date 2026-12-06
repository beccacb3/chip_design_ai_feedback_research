### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When the write enable (we) is asserted and the FIFO is not full, the data
on din must be written to the memory location pointed to by the write
pointer (wp). The write pointer must then be incremented (wrapping around
due to its 2-bit width) to point to the next write location. The write
pointer increment is calculated as wp_p1 = wp + 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_WRITE_OPERATION tests...
Test 1: write_when_not_full
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:96: FAIL: [REQ_WRITE_OPERATION] Empty flag asserted after write operation
       Time: 36000 Scope: tb_REQ_WRITE_OPERATION.write_check
