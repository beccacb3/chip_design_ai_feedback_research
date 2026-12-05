### Requirement Group `[REQ_GRAY_ENCODING]`
Requirement: The write pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one. The read pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:71: FAIL: [REQ_GRAY_ENCODING] Write pointer mismatch: expected 1, got 2
       Time: 146000 Scope: tb_REQ_GRAY_ENCODING.check_write_gray
