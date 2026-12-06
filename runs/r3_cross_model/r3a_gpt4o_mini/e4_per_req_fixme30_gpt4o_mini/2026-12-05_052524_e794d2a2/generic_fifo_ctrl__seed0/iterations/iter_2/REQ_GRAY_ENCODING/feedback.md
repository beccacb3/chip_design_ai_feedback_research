### Requirement Group `[REQ_GRAY_ENCODING]`
Requirement: The write pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one. The read pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_GRAY_ENCODING.sv:111: FAIL: [REQ_GRAY_ENCODING] Write Pointer Gray Code mismatch: expected 0, got 1
       Time: 27000 Scope: tb_REQ_GRAY_ENCODING.check_gray_encoding
