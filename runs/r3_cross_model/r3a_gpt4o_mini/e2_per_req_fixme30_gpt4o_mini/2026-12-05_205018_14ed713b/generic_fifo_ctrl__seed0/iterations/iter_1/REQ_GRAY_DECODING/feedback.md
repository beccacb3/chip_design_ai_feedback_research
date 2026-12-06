### Requirement Group `[REQ_GRAY_DECODING]`
Requirement: The synchronized write Gray code must be converted back to binary for use in the read clock domain.
This conversion is performed bit-by-bit from MSB to LSB. The synchronized read Gray code must be converted back to binary for use in the write clock domain.
This conversion is performed bit-by-bit from MSB to LSB.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_DECODING.sv:91: FAIL: [REQ_GRAY_DECODING] Write Gray code conversion failed. Expected: 0000, Got: 0001
       Time: 35000 Scope: tb_REQ_GRAY_DECODING.test_write_gray_code_conversion
