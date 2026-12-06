### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_write_gray_zero...
PASS: write_gray_zero
Running test_write_gray_nonzero...
PASS: write_gray_nonzero
Running test_read_gray_zero...
PASS: read_gray_zero
Running test_read_gray_nonzero...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_DECODING.sv:313: FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: walmost_full should be deasserted after 2 reads from full
       Time: 1585000 Scope: tb_REQ_GRAY_DECODING.test_read_gray_nonzero
