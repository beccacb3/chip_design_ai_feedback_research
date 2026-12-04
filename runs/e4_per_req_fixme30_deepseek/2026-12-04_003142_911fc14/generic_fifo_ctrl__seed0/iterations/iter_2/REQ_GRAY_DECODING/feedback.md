### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_GRAY_DECODING.sv:91: FAIL: [REQ_GRAY_DECODING] Write pointer mismatch after write: expected 1, got 0
       Time: 606000 Scope: tb_REQ_GRAY_DECODING.do_write
