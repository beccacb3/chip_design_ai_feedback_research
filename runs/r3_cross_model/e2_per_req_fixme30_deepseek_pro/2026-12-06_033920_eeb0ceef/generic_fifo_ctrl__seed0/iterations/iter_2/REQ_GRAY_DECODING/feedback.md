### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test REQ_GRAY_DECODING: Gray-to-Binary Conversion ===
Test 1: write_gray_zero
  write_gray_zero PASSED
Test 2: write_gray_nonzero
  write_gray_nonzero value=1 PASSED
  write_gray_nonzero value=2 PASSED
  write_gray_nonzero value=3 PASSED
  write_gray_nonzero value=4 PASSED
  write_gray_nonzero value=5 PASSED
  write_gray_nonzero value=6 PASSED
  write_gray_nonzero value=7 PASSED
Test 3: read_gray_zero
  read_gray_zero PASSED
Test 4: read_gray_nonzero
  read_gray_nonzero value=1 PASSED
  read_gray_nonzero value=2 PASSED
  read_gray_nonzero value=3 PASSED
  read_gray_nonzero value=4 PASSED
  read_gray_nonzero value=5 PASSED
  read_gray_nonzero value=6 PASSED
  read_gray_nonzero value=7 PASSED
Test 5: Wrap-around write pointer
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_GRAY_DECODING.sv:137: FAIL: [REQ_GRAY_DECODING] Write Gray encoding mismatch. wr_ptr=1111, expected_gray=0100, wr_gray=1000
       Time: 2620000 Scope: tb_REQ_GRAY_DECODING.check_wr_gray_encoding
