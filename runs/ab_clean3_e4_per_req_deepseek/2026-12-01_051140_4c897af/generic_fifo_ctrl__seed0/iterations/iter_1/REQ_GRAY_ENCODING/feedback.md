### Requirement Group `[REQ_GRAY_ENCODING]`
Requirement: The write pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one. The read pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_GRAY_ENCODING] Write pointer zero check passed
INFO: [REQ_GRAY_ENCODING] Read pointer zero check passed
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:77: FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch in write_pointer_nonzero scenario. Expected 0x3, got 0x2
       Time: 76000 Scope: tb_REQ_GRAY_ENCODING.check_write_gray
