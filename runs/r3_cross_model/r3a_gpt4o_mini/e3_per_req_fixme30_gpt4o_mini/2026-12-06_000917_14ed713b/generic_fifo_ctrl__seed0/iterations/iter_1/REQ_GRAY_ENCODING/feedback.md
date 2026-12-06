### Requirement Group `[REQ_GRAY_ENCODING]`
Requirement: The write pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one. The read pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:116: FAIL: [REQ_GRAY_ENCODING] Expected Gray code 11, got 10 for write_pointer_nonzero
       Time: 65000 Scope: tb_REQ_GRAY_ENCODING.check_gray_encoding
