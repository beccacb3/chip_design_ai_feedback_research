### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When the read enable (re) is asserted and the FIFO is not empty, the data
from the memory location pointed to by the read pointer (rp) must be
presented on dout. The read pointer must then be incremented (wrapping
around due to its 2-bit width) to point to the next read location. The
read pointer increment is calculated as rp_p1 = rp + 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:82: FAIL: [REQ_READ_OPERATION] Expected dout = aa, got dout = bb
       Time: 80000 Scope: tb_REQ_READ_OPERATION.check_output
