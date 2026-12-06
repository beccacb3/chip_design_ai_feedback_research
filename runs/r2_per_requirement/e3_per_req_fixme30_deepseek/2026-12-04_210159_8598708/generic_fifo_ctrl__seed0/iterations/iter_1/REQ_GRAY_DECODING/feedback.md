### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_gray_zero scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_DECODING.sv:156: FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO incorrectly shows empty after writes
       Time: 77000 Scope: tb_REQ_GRAY_DECODING.check_write_gray_decoding
